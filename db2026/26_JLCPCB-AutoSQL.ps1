# JLCPCB CSV -> SQLite -> 15 SQL exercises
# Windows PowerShell 5.1 / PowerShell 7; Python 3.10+ required.
[CmdletBinding()]
param(
    [string]$OutputDir = (Join-Path $PSScriptRoot 'JLCPCB_data'),
    [switch]$UseLocalCsv,
    [switch]$Step,
    [switch]$AutoRun
)
if ($Step -and $AutoRun) { throw "-Step and -AutoRun cannot be combined." }
$ErrorActionPreference = 'Stop'
$timer = [System.Diagnostics.Stopwatch]::StartNew()
$utf8 = New-Object System.Text.UTF8Encoding($false)
$OutputDir = [System.IO.Path]::GetFullPath($OutputDir)
[void][System.IO.Directory]::CreateDirectory($OutputDir)
$csvPath = Join-Path $OutputDir 'jlcpcb-components-basic-preferred.csv'
$schemaPath = Join-Path $OutputDir 'schema.sql'
$queryPath = Join-Path $OutputDir 'queries.sql'
$sourceUrl = 'https://cdfer.github.io/jlcpcb-parts-database/jlcpcb-components-basic-preferred.csv'
$python = Get-Command python.exe -ErrorAction SilentlyContinue
$pythonArgs = @()
if (-not $python) {
    $python = Get-Command py.exe -ErrorAction SilentlyContinue
    if ($python) { $pythonArgs = @('-3') }
}
if (-not $python) { $python = Get-Command python -ErrorAction SilentlyContinue }
if (-not $python) { throw 'Python 3.10+ is required. Install Python or activate your conda environment.' }
& $python.Source @pythonArgs -c "import sys,sqlite3; assert sys.version_info >= (3,10); assert sqlite3.connect(':memory:').execute('select json_valid(?)',('{}',)).fetchone()[0] == 1"
# Check the Python version and JSON support independently using the embedded main script as well.
if ($LASTEXITCODE -ne 0) { throw 'Python 3.10+ with SQLite JSON support is required.' }
Write-Host "Start: $(Get-Date -Format 'yyyy-MM-dd HH:mm:ss')"
Write-Host "Output directory: $OutputDir"
$downloadTemp = $csvPath + '.part-' + [Guid]::NewGuid().ToString('N')
$workerPath = Join-Path $OutputDir ('.jlcpcb-worker-' + [Guid]::NewGuid().ToString('N') + '.py')
try {
    Write-Host '[1/5] Acquire CSV' -ForegroundColor Cyan
    if ($UseLocalCsv) {
        if (-not (Test-Path -LiteralPath $csvPath -PathType Leaf)) { throw "Local CSV not found: $csvPath" }
    } else {
        if ($PSVersionTable.PSEdition -eq 'Desktop') {
            [System.Net.ServicePointManager]::SecurityProtocol = [System.Net.ServicePointManager]::SecurityProtocol -bor [System.Net.SecurityProtocolType]::Tls12
        }
        Invoke-WebRequest -Uri $sourceUrl -OutFile $downloadTemp -UseBasicParsing -TimeoutSec 120
        $header = Get-Content -LiteralPath $downloadTemp -Encoding UTF8 -TotalCount 1
        if ($header -notmatch '^"?lcsc"?,' -or $header -notmatch 'manufacturer' -or $header -notmatch 'price') {
            throw 'Downloaded file is not the expected JLCPCB CSV.'
        }
        Move-Item -LiteralPath $downloadTemp -Destination $csvPath -Force
    }
    Write-Host ("CSV size: {0:N0} bytes" -f (Get-Item -LiteralPath $csvPath).Length)
    Write-Host '[2/5] Prepare SQL files and SQLite worker' -ForegroundColor Cyan
    $schema = @'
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
'@
    $queries = @'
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
'@
    $worker = @'
import csv
import pathlib
import sqlite3
import sys
import tempfile
import os
import shutil
from datetime import datetime
from contextlib import closing

root = pathlib.Path(sys.argv[1])
step = "--step" in sys.argv
# Keep console output usable even in legacy Windows code pages.
for stream in (sys.stdout, sys.stderr):
    if hasattr(stream, "reconfigure"):
        stream.reconfigure(errors="backslashreplace")
source = root / "jlcpcb-components-basic-preferred.csv"
target = root / "jlcpcb.db"
required = {"lcsc","manufacturer","category","subcategory","mfr","package","stock","attributes","price","basic","preferred","fetched_at","description","datasheet","Assembly Process","Min Order Qty","Attrition Qty"}
def ident(s):
    return '"' + s.replace('"', '""') + '"'
with source.open(encoding="utf-8-sig", newline="") as f:
    reader = csv.reader(f)
    headers = next(reader)
    rows = list(reader)
if not required.issubset(headers) or not rows or any(len(r) != len(headers) for r in rows):
    raise ValueError("Unexpected CSV format")
if any(not r[headers.index("lcsc")].isdigit() for r in rows):
    raise ValueError("Invalid LCSC component number")
print(f"[3/5] Build SQLite from {len(rows)} CSV rows", flush=True)
fd, name = tempfile.mkstemp(prefix=".jlcpcb-", suffix=".db", dir=root)
os.close(fd)
tmp = pathlib.Path(name)
try:
    with closing(sqlite3.connect(tmp)) as con:
        con.execute("PRAGMA foreign_keys=ON")
        con.execute("CREATE TABLE raw_parts (source_row INTEGER PRIMARY KEY," + ",".join(ident(h)+" TEXT" for h in headers)+")")
        con.executemany("INSERT INTO raw_parts VALUES ("+",".join("?" for _ in range(len(headers)+1))+")", ((i,*r) for i,r in enumerate(rows,1)))
        con.executescript((root/"schema.sql").read_text(encoding="utf-8"))
        if con.execute("PRAGMA integrity_check").fetchone()[0] != "ok":
            raise RuntimeError("SQLite integrity check failed")
        if con.execute("PRAGMA foreign_key_check").fetchall():
            raise RuntimeError("SQLite foreign key check failed")
        con.commit()
    if target.exists():
        stamp = datetime.now().strftime("%Y%m%d-%H%M%S-%f")
        backup = root / ("jlcpcb-backup-" + stamp + ".db")
        shutil.copy2(target, backup)
        print("Previous SQLite backed up:", backup)
    os.replace(tmp, target)
finally:
    tmp.unlink(missing_ok=True)
print("[4/5] Tables, record counts and schema", flush=True)
with closing(sqlite3.connect(target)) as con:
    table_names = [row[0] for row in con.execute("SELECT name FROM sqlite_master WHERE type='table' AND name NOT LIKE 'sqlite_%' ORDER BY name")]
    for table in table_names:
        count = con.execute("SELECT COUNT(*) FROM "+ident(table)).fetchone()[0]
        print(f"  {table}: {count:,}")
    schema = "\n\n".join(row[0]+";" for row in con.execute("SELECT sql FROM sqlite_master WHERE sql IS NOT NULL AND name NOT LIKE 'sqlite_%' ORDER BY type,name"))
    (root/"database-schema.txt").write_text(schema+"\n", encoding="utf-8")
    print("Database size:", target.stat().st_size, "bytes")
    print(schema)
    print("[5/5] Execute SQL exercises", flush=True)
    statements = []
    buf = ""
    for line in (root/"queries.sql").read_text(encoding="utf-8").splitlines(keepends=True):
        buf += line
        if sqlite3.complete_statement(buf):
            statements.append(buf.strip())
            buf = ""
    if buf.strip():
        raise ValueError("Incomplete SQL statement")
    explanations = [('全体の件数を確認', '元CSVの行数と、部品番号の重複を除いた部品数をCOUNT(*)で比較します。'),
     ('部品の分類別集計', 'componentsとcategoriesをJOINし、GROUP BYで部品分類ごとの件数を集計します。'),
     ('メーカー別ランキング', 'メーカー情報をJOINし、COUNT(*)で部品数を計算して降順に並べます。'),
     ('基本部品と推奨部品の比較', 'basic・preferredの組合せでGROUP BYし、それぞれの部品数を比較します。'),
     ('パッケージ別の件数', '部品のpackageごとに集計し、よく使われる実装形状を調べます。'),
     ('在庫数の上位部品', '部品情報を在庫数で降順に並べ、LIMITで上位15件を取り出します。'),
     ('100個購入時の低価格部品', '部品と数量別価格をJOINし、100個が該当する価格帯の安い順に表示します。'),
     ('分類別平均単価', '100個購入時の単価を分類ごとにAVGで平均し、比較します。'),
     ('分類別の在庫上位3部品', 'ROW_NUMBERのウィンドウ関数で各分類内の在庫順位を付け、上位3件を抽出します。'),
     ('部品属性の種類別集計', 'specificationsの属性名別に件数を数え、よく収録されている属性を調べます。'),
     ('抵抗器の抵抗値検索', '部品と属性をJOINし、LIKEでResistanceを含む属性名を検索します。'),
     ('複数の実装条件を持つ部品', '部品と実装条件をJOINし、HAVING COUNT(*) > 1で条件が複数ある部品だけを抽出します。'),
     ('数量別価格と割引率', 'pricesを2回JOINして1個と1000個購入時の単価を比較し、割引率を計算します。'),
     ('メーカーと部品分類の組合せ', 'メーカーと分類の2項目でGROUP BYし、どのメーカーがどの分類の部品を多く扱うかを調べます。'),
     ('元CSVの重複調査', 'LCSC部品番号ごとにCOUNT(*)を計算し、HAVINGで複数行ある番号だけを表示します。')]
    executed = skipped = 0
    with (root/"query_results.txt").open("w", encoding="utf-8") as out:
        def emit(s=""):
            print(s, flush=True)
            print(s, file=out, flush=True)
        for i, sql in enumerate(statements, 1):
            emit(f"\n--- SQL {i}/{len(statements)} ---")
            if i <= len(explanations):
                title, description = explanations[i-1]
                emit("目的: " + title)
                emit("説明: " + description)
            emit("SQL:")
            emit(sql)
            if step:
                while True:
                    try:
                        answer = input("このSQLを実行しますか？ [Y/n] (Enter=Y): ").strip().lower()
                    except EOFError:
                        raise RuntimeError("Input unavailable. Run with -AutoRun to execute without confirmation.")
                    if answer in {"", "y", "yes", "n", "no"}:
                        break
                    print("Y または n を入力してください。", flush=True)
                if answer in {"n", "no"}:
                    emit("スキップ: SQLを実行しませんでした。")
                    skipped += 1
                    continue
            emit("実行結果:")
            cur = con.execute(sql)
            executed += 1
            emit(" | ".join(d[0] for d in cur.description))
            n = 0
            for row in cur:
                emit(" | ".join("" if x is None else str(x) for x in row))
                n += 1
            emit(f"Result rows: {n}")
        emit(f"\nSQL実行: {executed}件 / スキップ: {skipped}件 / 合計: {len(statements)}件")
print("SQLite:", target)
'@
    [IO.File]::WriteAllText($schemaPath, $schema + [Environment]::NewLine, $utf8)
    [IO.File]::WriteAllText($queryPath, $queries + [Environment]::NewLine, $utf8)
    [IO.File]::WriteAllText($workerPath, $worker + [Environment]::NewLine, $utf8)
    $argsForWorker = @($workerPath, $OutputDir)
    if (-not $AutoRun) { $argsForWorker += '--step' }
    & $python.Source @pythonArgs @argsForWorker
    if ($LASTEXITCODE -ne 0) { throw "SQLite processing failed (exit $LASTEXITCODE)." }
    Write-Host "Finished in $($timer.Elapsed.ToString())" -ForegroundColor Green
    Write-Host "Files: $OutputDir"
} finally {
    if (Test-Path -LiteralPath $downloadTemp) { Remove-Item -LiteralPath $downloadTemp -Force }
    if (Test-Path -LiteralPath $workerPath) { Remove-Item -LiteralPath $workerPath -Force }
    $timer.Stop()
}
