-- 01. Number of CSV rows and unique components
SELECT (SELECT COUNT(*) FROM raw_parts) AS csv_rows,
       (SELECT COUNT(*) FROM components) AS unique_parts;

-- 02. Category counts (JOIN + GROUP BY)
SELECT c.category,COUNT(*) AS parts
FROM components p JOIN categories c USING(category_id)
GROUP BY c.category ORDER BY parts DESC;

-- 03. Top manufacturers (JOIN + GROUP BY)
SELECT m.name,COUNT(*) AS parts
FROM components p JOIN manufacturers m USING(manufacturer_id)
GROUP BY m.name ORDER BY parts DESC LIMIT 15;

-- 04. Basic versus preferred
SELECT basic,preferred,COUNT(*) AS parts
FROM components GROUP BY basic,preferred;

-- 05. Package frequency
SELECT package,COUNT(*) AS parts FROM components
GROUP BY package ORDER BY parts DESC LIMIT 15;

-- 06. Highest stock
SELECT lcsc,mfr,manufacturer,category,stock FROM parts
ORDER BY stock DESC LIMIT 15;

-- 07. Cheapest components at quantity 100 (catalog price tier)
SELECT p.lcsc,p.mfr,p.manufacturer,t.unit_price
FROM parts p JOIN prices t USING(lcsc)
WHERE t.qty_min<=100 AND (t.qty_max>=100 OR t.qty_max IS NULL)
ORDER BY t.unit_price,p.lcsc LIMIT 20;

-- 08. Average unit price by category at quantity 100
SELECT p.category,COUNT(*) AS n,ROUND(AVG(t.unit_price),6) AS avg_unit_price
FROM parts p JOIN prices t USING(lcsc)
WHERE t.qty_min<=100 AND (t.qty_max>=100 OR t.qty_max IS NULL)
GROUP BY p.category ORDER BY avg_unit_price;

-- 09. Top 3 stocked parts within each category (window function)
WITH ranked AS (
 SELECT lcsc,mfr,category,stock,
 ROW_NUMBER() OVER(PARTITION BY category ORDER BY stock DESC,lcsc) AS pos
 FROM parts
)
SELECT * FROM ranked WHERE pos<=3 ORDER BY category,pos;

-- 10. Frequently available specification fields
SELECT attribute,COUNT(*) AS parts FROM specifications
GROUP BY attribute ORDER BY parts DESC LIMIT 20;

-- 11. Search resistors by exact raw resistance attribute
SELECT p.lcsc,p.mfr,p.manufacturer,s.attribute,s.value
FROM parts p JOIN specifications s USING(lcsc)
WHERE p.category='Resistors' AND s.attribute LIKE '%Resistance%'
ORDER BY p.lcsc LIMIT 20;

-- 12. Multiple distinct assembly conditions per component
SELECT p.lcsc,p.mfr,COUNT(*) AS options
FROM parts p JOIN assembly_options a USING(lcsc)
GROUP BY p.lcsc,p.mfr HAVING COUNT(*)>1
ORDER BY options DESC,p.lcsc;

-- 13. Quantity discount: compare price tier at 1 and 1000 units
SELECT p.lcsc,p.mfr,a.unit_price AS price_1,b.unit_price AS price_1000,
 ROUND(100.0*(1-b.unit_price/a.unit_price),2) AS discount_pct
FROM parts p JOIN prices a USING(lcsc) JOIN prices b USING(lcsc)
WHERE a.qty_min=1 AND a.unit_price>0
 AND b.qty_min<=1000 AND (b.qty_max>=1000 OR b.qty_max IS NULL)
ORDER BY discount_pct DESC,p.lcsc LIMIT 20;

-- 14. Manufacturer and category cross-tab
SELECT manufacturer,category,COUNT(*) AS parts FROM parts
GROUP BY manufacturer,category ORDER BY parts DESC LIMIT 20;

-- 15. Raw row duplication audit
SELECT lcsc,COUNT(*) AS raw_rows FROM raw_parts
GROUP BY lcsc HAVING COUNT(*)>1 ORDER BY raw_rows DESC,lcsc;
