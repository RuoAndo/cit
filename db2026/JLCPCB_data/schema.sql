-- Input: raw_parts (all original CSV rows retained).
PRAGMA foreign_keys = ON;
BEGIN;
CREATE TABLE manufacturers (
  manufacturer_id INTEGER PRIMARY KEY,
  name TEXT NOT NULL UNIQUE
);
CREATE TABLE categories (
  category_id INTEGER PRIMARY KEY,
  category TEXT NOT NULL,
  subcategory TEXT NOT NULL,
  UNIQUE(category,subcategory)
);
INSERT INTO manufacturers(name)
SELECT DISTINCT COALESCE(NULLIF(TRIM(manufacturer),''),'(unknown)')
FROM raw_parts ORDER BY 1;
INSERT INTO categories(category,subcategory)
SELECT DISTINCT COALESCE(NULLIF(TRIM(category),''),'(unknown)'),
       COALESCE(NULLIF(TRIM(subcategory),''),'(unknown)')
FROM raw_parts ORDER BY 1,2;
CREATE TABLE components (
  lcsc INTEGER PRIMARY KEY,
  source_row INTEGER NOT NULL REFERENCES raw_parts(source_row),
  manufacturer_id INTEGER NOT NULL REFERENCES manufacturers(manufacturer_id),
  category_id INTEGER NOT NULL REFERENCES categories(category_id),
  mfr TEXT, package TEXT, stock INTEGER, basic INTEGER, preferred INTEGER,
  description TEXT, datasheet TEXT, fetched_at INTEGER
);
-- One record per LCSC code: latest fetched_at, then first CSV row.
CREATE TEMP VIEW chosen AS
SELECT * FROM (
 SELECT *, ROW_NUMBER() OVER(PARTITION BY CAST(lcsc AS INTEGER)
 ORDER BY CAST(fetched_at AS INTEGER) DESC, source_row) AS rn
 FROM raw_parts
) WHERE rn=1;
INSERT INTO components
SELECT CAST(r.lcsc AS INTEGER),r.source_row,m.manufacturer_id,c.category_id,
       r.mfr,r.package,CAST(NULLIF(r.stock,'') AS INTEGER),
       CAST(r.basic AS INTEGER),CAST(r.preferred AS INTEGER),r.description,
       r.datasheet,CAST(NULLIF(r.fetched_at,'') AS INTEGER)
FROM chosen r
JOIN manufacturers m ON m.name=COALESCE(NULLIF(TRIM(r.manufacturer),''),'(unknown)')
JOIN categories c ON c.category=COALESCE(NULLIF(TRIM(r.category),''),'(unknown)')
 AND c.subcategory=COALESCE(NULLIF(TRIM(r.subcategory),''),'(unknown)');
CREATE TABLE assembly_options (
  option_id INTEGER PRIMARY KEY,
  lcsc INTEGER NOT NULL REFERENCES components(lcsc),
  process TEXT, min_order_qty INTEGER, attrition_qty INTEGER
);
INSERT INTO assembly_options(lcsc,process,min_order_qty,attrition_qty)
SELECT DISTINCT CAST(lcsc AS INTEGER),"Assembly Process",
 CAST(NULLIF("Min Order Qty",'') AS INTEGER),CAST(NULLIF("Attrition Qty",'') AS INTEGER)
FROM raw_parts;
CREATE TABLE specifications (
 lcsc INTEGER NOT NULL REFERENCES components(lcsc),
 attribute TEXT NOT NULL, value TEXT,
 PRIMARY KEY(lcsc,attribute)
);
INSERT INTO specifications
SELECT CAST(r.lcsc AS INTEGER),j.key,CAST(j.value AS TEXT)
FROM chosen r, json_each(CASE WHEN json_valid(r.attributes) THEN r.attributes ELSE '{}' END) j
WHERE json_type(CASE WHEN json_valid(r.attributes) THEN r.attributes ELSE '{}' END)='object';
CREATE TABLE prices (
 lcsc INTEGER NOT NULL REFERENCES components(lcsc),
 qty_min INTEGER NOT NULL, qty_max INTEGER, unit_price REAL NOT NULL,
 PRIMARY KEY(lcsc,qty_min)
);
-- Split strings like 1-49:0.0887,50-149:0.0707,6000-:0.0451.
INSERT INTO prices
WITH RECURSIVE split(lcsc,rest,item) AS (
 SELECT CAST(lcsc AS INTEGER),price||',','' FROM chosen WHERE price <> ''
 UNION ALL
 SELECT lcsc,substr(rest,instr(rest,',')+1),substr(rest,1,instr(rest,',')-1)
 FROM split WHERE rest<>''
), bits AS (
 SELECT lcsc,substr(item,1,instr(item,':')-1) AS qty,
 substr(item,instr(item,':')+1) AS amount
 FROM split WHERE item<>'' AND instr(item,':')>0
)
SELECT lcsc,CAST(substr(qty,1,instr(qty,'-')-1) AS INTEGER),
 CAST(NULLIF(substr(qty,instr(qty,'-')+1),'') AS INTEGER),
 CAST(amount AS REAL) FROM bits WHERE instr(qty,'-')>0;
CREATE INDEX ix_components_category ON components(category_id);
CREATE INDEX ix_components_manufacturer ON components(manufacturer_id);
CREATE INDEX ix_specs_attribute ON specifications(attribute);
CREATE INDEX ix_assembly_lcsc ON assembly_options(lcsc);
CREATE VIEW parts AS
SELECT p.*,m.name AS manufacturer,c.category,c.subcategory
FROM components p JOIN manufacturers m USING(manufacturer_id)
JOIN categories c USING(category_id);
DROP VIEW chosen;
COMMIT;
