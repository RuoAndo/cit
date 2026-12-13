param([string]$Folder=$PSScriptRoot,[string]$Python='python',[switch]$SchemaOnly)
$ErrorActionPreference='Stop'
$dest=(Resolve-Path -LiteralPath $Folder).ProviderPath
$mode = if ($SchemaOnly) { 'schema' } else { 'build' }
$program=@'
import sqlite3,csv,sys,io,tempfile,time
from pathlib import Path
from urllib.request import urlopen
root=Path(sys.argv[1]).resolve()
only=sys.argv[2]=='schema'
base='https://www.toukei.metro.tokyo.lg.jp/juukiy/2026/jy26qv'
age='young INTEGER,working_age INTEGER,senior INTEGER'
spec=[('0100','population','households INTEGER,population INTEGER,male INTEGER,female INTEGER,density REAL',[3,4,5,6,7]),
('0301','age_total',age,[3,6,9]),('0302','age_japanese',age,[3,6,9]),('0303','age_foreign',age,[3,6,9]),
('0400','geography','area_km2 REAL,persons_per_household REAL',[3,5])]
view_sql = """
CREATE VIEW merged AS SELECT p.*,a.young,a.working_age,a.senior,
j.young+j.working_age+j.senior AS japanese_population,
f.young+f.working_age+f.senior AS foreign_population,
round(100.0*a.senior/p.population,2) AS senior_pct,
g.area_km2,g.persons_per_household
FROM population p JOIN age_total a USING(code,year)
JOIN age_japanese j USING(code,year)
JOIN age_foreign f USING(code,year)
JOIN geography g USING(code,year)"""
schema_sql = """
            SELECT sql FROM sqlite_master
            WHERE sql IS NOT NULL AND name NOT GLOB 'sqlite_*'
            ORDER BY CASE type WHEN 'table' THEN 1 WHEN 'view' THEN 2
            WHEN 'index' THEN 3 ELSE 4 END, name"""
attach_sql = """ATTACH DATABASE ? AS src"""
merge_sql = """CREATE TABLE main.merged AS SELECT * FROM src.merged ORDER BY code"""
index_sql = """CREATE UNIQUE INDEX merged_key ON merged(code,year)"""

create_sql={t:f'CREATE TABLE {t}(code TEXT,year INTEGER,city TEXT,{cols},PRIMARY KEY(code,year))' for _,t,cols,_ in spec}
insert_sql={t:'INSERT INTO '+t+' VALUES ('+','.join(['?']*(3+len(idx)))+')' for _,t,_,idx in spec}

examples="-- 01 \u4eba\u53e3\u4e0a\u4f4d10\u81ea\u6cbb\u4f53\u3067\u90fd\u4eba\u53e3\u306e\u4f55\uff05\u3092\u5360\u3081\u308b\u304b\nSELECT city, population,\n       ROUND(100.0 * SUM(population) OVER (ORDER BY population DESC, code)\n             / SUM(population) OVER (), 2) AS cumulative_pct\nFROM merged ORDER BY population DESC, code LIMIT 10;\n\n-- 02 \u4eba\u53e3\u9806\u4f4d\u3088\u308a\u4eba\u53e3\u5bc6\u5ea6\u9806\u4f4d\u304c\u5927\u304d\u304f\u4e0a\u304c\u308b\u81ea\u6cbb\u4f53\u306f\u3069\u3053\u304b\nWITH r AS (\n  SELECT city, density, RANK() OVER (ORDER BY population DESC) AS pop_rank,\n         RANK() OVER (ORDER BY density DESC) AS density_rank\n  FROM merged\n)\nSELECT *, pop_rank - density_rank AS rank_gain\nFROM r ORDER BY rank_gain DESC, city LIMIT 5;\n\n-- 03 23\u533a\u3068\u533a\u5916\u3067\u5e74\u5c11\u4eba\u53e3\u3068\u9ad8\u9f62\u8005\u306e\u5272\u5408\u306f\u3069\u3046\u9055\u3046\u304b\nSELECT CASE WHEN code BETWEEN '13101' AND '13123' THEN '23\u533a'\n            ELSE '\u533a\u5916' END AS region,\n       SUM(population) AS people,\n       ROUND(100.0*SUM(young)/SUM(population),2) AS young_pct,\n       ROUND(100.0*SUM(senior)/SUM(population),2) AS senior_pct\nFROM merged GROUP BY region;\n\n-- 04 \u9ad8\u9f62\u5316\u7387\u306e\u81ea\u6cbb\u4f53\u5358\u7d14\u5e73\u5747\u3068\u90fd\u5168\u4f53\u306e\u7387\u306f\u3069\u308c\u3060\u3051\u9055\u3046\u304b\nSELECT ROUND(AVG(100.0*senior/population),2) AS municipal_mean_pct,\n       ROUND(100.0*SUM(senior)/SUM(population),2) AS tokyo_pct\nFROM merged;\n\n-- 05 \u5e74\u5c11\u4eba\u53e3100\u4eba\u5f53\u305f\u308a\u306e\u9ad8\u9f62\u8005\u304c\u6700\u3082\u5c11\u306a\u3044\u81ea\u6cbb\u4f53\u306f\u3069\u3053\u304b\nSELECT city, young, senior, ROUND(100.0*senior/young,1) AS seniors_per_100\nFROM merged WHERE young>0 ORDER BY 1.0*senior/young, code LIMIT 5;\n\n-- 06 \u5916\u56fd\u4eba\u4eba\u53e3\u306e\u5272\u5408\u304c\u90fd\u5168\u4f53\u3088\u308a\u4f55\u30dd\u30a4\u30f3\u30c8\u9ad8\u3044\u304b\nWITH t AS (SELECT 100.0*SUM(foreign_population)/SUM(population) AS pct FROM merged)\nSELECT city, foreign_population,\n       ROUND(100.0*foreign_population/population,2) AS foreign_pct,\n       ROUND(100.0*foreign_population/population-t.pct,2) AS gap_pt\nFROM merged CROSS JOIN t ORDER BY gap_pt DESC, code LIMIT 5;\n\n-- 07 23\u533a\u30671\u4e16\u5e2f\u5f53\u305f\u308a\u4eba\u54e1\u304c\u6700\u3082\u5c11\u306a\u3044\u533a\u3068\u591a\u3044\u533a\u306f\u3069\u3053\u304b\nWITH w AS (SELECT city, persons_per_household AS size FROM merged\n           WHERE code BETWEEN '13101' AND '13123')\nSELECT * FROM w WHERE size IN ((SELECT MIN(size) FROM w),(SELECT MAX(size) FROM w))\nORDER BY size, city;\n\n-- 08 \u4eba\u53e3\u304c\u8fd1\u3044\u306e\u306b\u4eba\u53e3\u5bc6\u5ea6\u304c\u5927\u304d\u304f\u9055\u3046\u81ea\u6cbb\u4f53\u306e\u7d44\u306f\u3069\u3053\u304b\n-- \u5927\u304d\u3044\u65b9\u306e\u4eba\u53e3\u304c\u5c0f\u3055\u3044\u65b9\u306e1.05\u500d\u4ee5\u5185\u306e\u7d44\u3092\u81ea\u5df1\u7d50\u5408\u3067\u62bd\u51fa\nSELECT a.city AS city_a, b.city AS city_b, a.population, b.population AS pop_b,\n       ROUND(MAX(a.density,b.density)/MIN(a.density,b.density),2) AS density_ratio\nFROM merged a JOIN merged b ON a.code<b.code AND a.year=b.year\nWHERE MAX(a.population,b.population)<=1.05*MIN(a.population,b.population)\n  AND MIN(a.density,b.density)>0\nORDER BY density_ratio DESC, a.code, b.code LIMIT 5;\n\n-- 09 \u4eba\u53e3\u5bc6\u5ea6\u304c\u4f4e\u3044\u9806\u306b4\u7fa4\u306b\u5206\u3051\u308b\u3068\u9ad8\u9f62\u5316\u7387\u306f\u3069\u3046\u5909\u308f\u308b\u304b\nWITH q AS (SELECT *, NTILE(4) OVER (ORDER BY density,code) AS grp FROM merged)\nSELECT grp, COUNT(*) AS cities, MIN(density) AS min_density, MAX(density) AS max_density,\n       ROUND(100.0*SUM(senior)/SUM(population),2) AS senior_pct\nFROM q GROUP BY grp ORDER BY grp;\n\n-- 10 \u65b0\u5bbf\u533a\u306b\u5e74\u9f62\u69cb\u6210\u304c\u8fd1\u3044\u81ea\u6cbb\u4f53\u306f\u3069\u3053\u304b\n-- \u5e74\u9f623\u533a\u5206\u306e\u69cb\u6210\u6bd4\u306e\u5dee\u306e\u7d76\u5bfe\u5024\u3092\u5408\u8a08\uff08\u30dd\u30a4\u30f3\u30c8\uff09\nWITH p AS (SELECT code, city, 100.0*young/population AS y,\n           100.0*working_age/population AS w, 100.0*senior/population AS s FROM merged)\nSELECT a.city, ROUND(ABS(a.y-b.y)+ABS(a.w-b.w)+ABS(a.s-b.s),3) AS distance_pt\nFROM p a JOIN p b ON b.code='13104' AND a.code<>b.code\nORDER BY distance_pt, a.code LIMIT 5;\n"
finished=False
import atexit
from collections import Counter
history=[]
stage=''
def track(conn,name):
    def record(q):
        history.append((stage,name,q.strip().rstrip(';')+';'))
        log('SQL> '+q)
    conn.set_trace_callback(record)
    return conn

@atexit.register
def summary():
    if not history:
        print("JOIN: 0")
        print('\u5b9f\u884c\u3057\u305fSQL\u306f0\u4ef6\u3067\u3059\u3002')
        return
    lines=[f'-- \u5b9f\u884cSQL\u4e00\u89a7  \u5408\u8a08 {len(history)}\u4ef6']
    prev=None
    for i,(step,name,q) in enumerate(history,1):
        if prev!=(step,name):
            lines.append(f'\n-- {step} | {name}')
            prev=(step,name)
        lines.append(f'-- [{i:04d}]\n{q}')
    counts=Counter(q.split()[0].upper() for _,_,q in history)
    lines.append('-- '+ ' / '.join(f'{k} {v}\u4ef6' for k,v in counts.items()))
    dest=out/'executed_sql.txt'
    report='\n'.join(lines)+'\n'
    dest.write_text(report,encoding='utf-8-sig')
    with logfile.open('a',encoding='utf-8-sig') as f: f.write(report)
    print(report,flush=True)
    print('\u5b9f\u884cSQL\u4e00\u89a7\u306e\u4fdd\u5b58\u5148',dest)
    import re
    joins=[]
    for i,(step,name,q) in enumerate(history,1):
        if not re.match(r'^(SELECT|CREATE\s+VIEW)\b',q,re.I): continue
        cnt=len(re.findall(r'\bJOIN\b',q,re.I))
        if not cnt: continue
        label='\u30d3\u30e5\u30fc\u5b9a\u7fa9' if q.upper().startswith('CREATE VIEW') else '\u7d50\u5408\u4ef6\u6570\u306e\u78ba\u8a8d'
        pretty=re.sub(r'\s+JOIN\s+', '\nJOIN ', q, flags=re.I)
        joins.append(f'-- [{i:04d}] {name} | {label} | JOIN\u53e5 {cnt}\u500b\n{pretty}')
    dest=out/'executed_join.sql'
    title=f'-- JOIN\u3092\u542b\u3080\u5b9f\u884cSQL\u4e00\u89a7  {len(joins)}\u6587'
    report=title+'\n\n'+'\n\n'.join(joins)+'\n'
    dest.write_text(report,encoding='utf-8')
    with logfile.open('a',encoding='utf-8-sig') as f: f.write(report)
    print('JOIN\u4e00\u89a7\u306e\u4fdd\u5b58\u5148',dest)
    print(report,flush=True)
    if finished:
        file=out/'25-Tokyo-10.sql'
        file.write_text(examples,encoding='utf-8')
        heading='=== SQL 10 | tokyo_merged.db | examples only (not executed) ==='
        print(heading,file,sep='\n')
        print(examples)
        with logfile.open('a',encoding='utf-8-sig') as f:
            print(heading,examples,sep='\n',file=f)
def ask(title,sql=()):
    global stage
    say=log if 'logfile' in globals() else print
    say('=== '+title+' ===')
    for q in sql: say(q.strip().rstrip(';')+';')
    while True:
        try: ans=input('Proceed? [Y/n] (Enter = Y) > ').strip().lower()
        except EOFError: ans='n'
        if ans in ('y',''): 
            stage=title
            say('Y  \u5b9f\u884c')
            return
        if ans=='n':
            say('n  \u3053\u3053\u3067\u7d42\u4e86\u3057\u307e\u3059\u3002')
            if 'logfile' in globals(): say('\u4fdd\u5b58\u5148 '+str(out))
            sys.exit(0)
        print('Y \u307e\u305f\u306f n \u3092\u5165\u529b\u3057\u3066\u304f\u3060\u3055\u3044\u3002')
names=['tokyo.db','tokyo_merged.db']
print('\u4fdd\u5b58\u5148\u306e\u89aa\u30d5\u30a9\u30eb\u30c0\u30fc',root)
if only:
    paths=[root/name for name in names if (root/name).is_file()]
    if not paths: sys.exit('No database in folder')
    print(*paths,sep='\n')
    ask('\u65e2\u5b58DB\u306e\u5b9a\u7fa9\u3092\u8868\u793a\u30fb\u4fdd\u5b58\uff08\u8aad\u307f\u53d6\u308a\u5c02\u7528\uff09',[schema_sql])
else:
    print('\u6771\u4eac\u90fd 2026\u5e741\u67081\u65e5  5\u8868 \u2192 tokyo.db \u2192 tokyo_merged.db / merged 62\u884c\xd716\u5217')
    for (key,t,_,_),label in zip(spec,['\u4eba\u53e3\u30fb\u4e16\u5e2f','\u5e74\u9f62\u5225\u4eba\u53e3','\u65e5\u672c\u4eba','\u5916\u56fd\u4eba','\u9762\u7a4d\u30fb\u4e16\u5e2f\u4eba\u54e1']):
        print(t,label,base+key+'.csv')
    ask('1/7 CSV 5\u4ef6\u306e\u53d6\u5f97\u3068\u4fdd\u5b58\uff08SQL\u306a\u3057\uff09')
out=Path(tempfile.mkdtemp(prefix='Schema-' if only else 'Tokyo2026-',dir=root))
start=time.monotonic()
logfile=out/'progress.log'
def log(msg):
    line=f"[{time.strftime('%H:%M:%S')} +{time.monotonic()-start:.2f}s] {msg}"
    with logfile.open('a',encoding='utf-8-sig') as f: print(line,file=f)
    print(line,flush=True)
def fail(kind,error,tb):
    import traceback
    log('\u51e6\u7406\u505c\u6b62 '+''.join(traceback.format_exception(kind,error,tb)))
sys.excepthook=fail
def schema(path,emit):
    con=track(sqlite3.connect(path.resolve().as_uri()+'?mode=ro',uri=True),path.name)
    try:
        ddl=[row[0]+';' for row in con.execute(schema_sql)]
    finally:
        con.close()
    dest=out/(path.stem+'_schema.sql')
    dest.write_text('\n\n'.join(ddl)+'\n',encoding='utf-8')
    emit(f'=== {path} | .schema | {len(ddl)} definitions ===')
    for sql in ddl: emit(sql)
    emit(f'Saved: {dest}')
if only:
    log(f'Schema only: {root}')
    paths=[root/x for x in ('tokyo.db','tokyo_merged.db') if (root/x).is_file()]
    if not paths:
        raise FileNotFoundError('Specify -Folder with the directory containing tokyo.db or tokyo_merged.db')
    for path in paths: schema(path,log)
    log(f'Done: {out}')
    sys.exit(0)
log(f'\u958b\u59cb \u6771\u4eac\u90fd 2026\u5e741\u67081\u65e5 5\u8868  \u4fdd\u5b58\u5148 {out}')
log(f'Python {sys.version.split()[0]} SQLite {sqlite3.sqlite_version}')
sources=[]
for i,(key,t,cols,idx) in enumerate(spec,1):
    url=base+key+'.csv'
    log(f'\u53d6\u5f97 [{i}/5] {t} {url}')
    for attempt in range(3):
        try:
            log(f'\u63a5\u7d9a \u8a66\u884c {attempt+1}/3')
            with urlopen(url,timeout=45) as res:
                size=res.headers.get('Content-Length','?')
                log(f'HTTP {res.status} \u4e88\u5b9a {size} bytes')
                data=b''
                while True:
                    block=res.read(2048)
                    if not block: break
                    data+=block
                    log(f'{t} \u53d7\u4fe1 {len(data)}/{size} bytes')
                if size!='?' and int(size)!=len(data): raise OSError('Incomplete download')
            break
        except OSError as err:
            log(f'\u901a\u4fe1\u30a8\u30e9\u30fc {err}')
            if attempt==2: raise
            log('2\u79d2\u5f8c\u306b\u518d\u8a66\u884c')
            time.sleep(2)
    (out/(t+'.csv')).write_bytes(data)
    sources.append(t+' '+url)
(out/'sources.txt').write_text('Source: Tokyo Metropolitan Government, Resident Register, 2026-01-01. Tables 1, 3-1, 3-2, 3-3, 4. Joined and processed. Hyphens in counts treated as zero.\nhttps://www.toukei.metro.tokyo.lg.jp/juukiy/2026/jy26000001.htm\n'+'\n'.join(sources),encoding='utf8')

ask('2/7 tokyo.db \u306b5\u30c6\u30fc\u30d6\u30eb\u3092\u4f5c\u6210',['BEGIN',*create_sql.values(),'COMMIT'])
db=sqlite3.connect(out/'tokyo.db',isolation_level=None)
track(db,'tokyo.db')
db.execute('BEGIN')
for q in create_sql.values(): db.execute(q)
db.execute('COMMIT')
ask('3/7 \u5404\u886862\u4ef6\u3092\u767b\u9332\u30fb\u4ef6\u6570\u78ba\u8a8d\uff08? \u306e\u5024\u306f\u5b9f\u884c\u30ed\u30b0\u306b\u8868\u793a\uff09',
    ['BEGIN']+[q for t in create_sql for q in (insert_sql[t],f'SELECT count(*) FROM {t}')]+['COMMIT'])
db.execute('BEGIN')
for key,t,cols,idx in spec:
    data=(out/(t+'.csv')).read_bytes()
    rows=csv.reader(io.StringIO(data.decode('utf-8-sig')))
    header=next(rows)
    if header[1]!='\u5730\u57df\u30b3\u30fc\u30c9': raise ValueError(url)
    log(f'{t}.csv \u4fdd\u5b58\u6e08\u307f  \u5217\u6570 {len(header)}  SQLite\u30c6\u30fc\u30d6\u30eb\u4f5c\u6210\u6e08\u307f')
    log('\u63a1\u7528\u5217 '+ ' | '.join(header[j] for j in [1,2]+idx))
    count=skipped=zero=0
    for r in rows:
        if not r or r[0]!='4':
            skipped+=1
            continue
        zero+=sum(r[j]=='-' for j in idx)
        if r[2]!=r[2].strip(): log(f'{r[1]} \u81ea\u6cbb\u4f53\u540d\u306e\u524d\u5f8c\u306e\u7a7a\u767d\u3092\u9664\u53bb')
        v=[r[1],2026,r[2].strip()]+[0 if r[j]=='-' else float(r[j]) for j in idx]
        db.execute(insert_sql[t],v)
        count+=1
        log(f'\u767b\u9332 {t} {count:02}/62 CSV\u884c{rows.line_num} {v[0]} {v[2]} '+ ' '.join(f'{k.split()[0]}={val:g}' for k,val in zip(cols.split(','),v[3:])))
    log(f'{t} \u767b\u9332 {count}\u4ef6  \u96c6\u8a08\u884c\u30fb\u6ce8\u8a18\u7b49\u306e\u9664\u5916 {skipped}\u884c  \u30cf\u30a4\u30d5\u30f3\u30920\u306b\u5909\u63db {zero}\u30bb\u30eb')
    if db.execute(f'SELECT count(*) FROM {t}').fetchone()[0]!=62: raise ValueError(t)

db.execute('COMMIT')
join='population'
checks=[]
for _,t,_,_ in spec[1:]:
    join+=f' JOIN {t} USING(code,year)'
    checks.append('SELECT count(*) FROM '+join)
ask('4/7 \u5730\u57df\u30b3\u30fc\u30c9\u30fb\u5e74\u3067JOIN\u3057\u3001merged\u30d3\u30e5\u30fc\u3092\u4f5c\u6210',checks+[view_sql])
log('\u7d50\u5408\u958b\u59cb \u30ad\u30fc code, year')
join='population'
for _,t,_,_ in spec[1:]:
    join+=f' JOIN {t} USING(code,year)'
    cnt=db.execute('SELECT count(*) FROM '+join).fetchone()[0]
    log(f'JOIN {t} \u7d50\u679c {cnt}\u4ef6 \u672a\u4e00\u81f4\u7d2f\u8a08 {62-cnt}\u4ef6')
    if cnt!=62: raise ValueError(t+' key mismatch')
db.execute(view_sql)

select='SELECT * FROM merged ORDER BY code'
ask('5/7 \u4eba\u53e3\u30fb\u7d50\u5408\u7d50\u679c\u306e\u691c\u7b97\u3068CSV\u51fa\u529b',['SELECT code,city,population,young+working_age+senior,japanese_population+foreign_population,male+female FROM merged ORDER BY code','SELECT count(*),sum(population) FROM merged WHERE population=young+working_age+senior AND population=japanese_population+foreign_population AND population=male+female',select])
for code,city,p,a,b,c in db.execute('SELECT code,city,population,young+working_age+senior,japanese_population+foreign_population,male+female FROM merged ORDER BY code'):
    status='OK' if p==a==b==c else 'NG'
    log(f'\u691c\u7b97 {code} {city} \u4eba\u53e3={p} \u5e74\u9f62\u8a08={a} \u56fd\u7c4d\u533a\u5206\u8a08={b} \u7537\u5973\u8a08={c} {status}')
n,total=db.execute('SELECT count(*),sum(population) FROM merged WHERE population=young+working_age+senior AND population=japanese_population+foreign_population AND population=male+female').fetchone()
log(f'\u691c\u7b97\u4e00\u81f4 {n}/62\u4ef6  \u4e00\u81f4\u5206\u306e\u4eba\u53e3\u8a08 {total}\u4eba  \u671f\u5f85\u5024 14077552\u4eba')
if n!=62 or total!=14077552: raise ValueError((n,total))
cur=db.execute('SELECT * FROM merged ORDER BY code')
with (out/'tokyo_merged.csv').open('w',encoding='utf-8-sig',newline='') as fp:
    w=csv.writer(fp)
    w.writerow([c[0] for c in cur.description])
    for k,row in enumerate(cur,1):
        w.writerow(row)
        if k%10==0 or k==62: log(f'CSV\u51fa\u529b {k}/62\u4ef6')

db.close()
src=str(out/'tokyo.db')
ask('6/7 tokyo_merged.db \u306b\u5b9f\u30c6\u30fc\u30d6\u30eb\u3068\u4e00\u610f\u7d22\u5f15\u3092\u4f5c\u6210',
    [attach_sql.replace('?',"'"+src.replace("'","''")+"'"),merge_sql,index_sql])
with sqlite3.connect(out/'tokyo_merged.db') as target:
    track(target,'tokyo_merged.db')
    target.execute(attach_sql,(str(out/'tokyo.db'),))
    target.execute(merge_sql)
    target.execute(index_sql)
target.close()

info=[schema_sql,'PRAGMA integrity_check',"SELECT type,name FROM sqlite_master WHERE type IN ('table','view') ORDER BY type,name"]
for t in [*create_sql,'merged']:
    info.extend([f'PRAGMA table_info({t})',f'SELECT count(*) FROM {t}',f'SELECT * FROM {t} ORDER BY code LIMIT 5'])
ask('7/7 \u4e21DB\u306e\u5b9a\u7fa9\u30fb\u6574\u5408\u6027\u30fb\u5148\u982d5\u884c\u30fb\u5168\u884c\u4e00\u81f4\u3092\u78ba\u8a8d\u3057\u4fdd\u5b58\uff08\u7d50\u5408\u5f8cDB\u306fmerged\u306e\u307f\uff09',info+[select])
report=[]
def show(msg):
    report.append(msg)
    log(msg)
for name in ('tokyo.db','tokyo_merged.db'):
    path=out/name
    schema(path,show)
    con=track(sqlite3.connect(path.resolve().as_uri()+'?mode=ro',uri=True),path.name)
    show(f'=== {name} | {path.stat().st_size} bytes | integrity_check={con.execute("PRAGMA integrity_check").fetchone()[0]} ===')
    for kind,t in con.execute("SELECT type,name FROM sqlite_master WHERE type IN ('table','view') ORDER BY type,name"):
        fields=list(con.execute(f'PRAGMA table_info({t})'))
        count=con.execute(f'SELECT count(*) FROM {t}').fetchone()[0]
        show(f'{kind} {t} | {count}\u884c {len(fields)}\u5217')
        show(' | '.join(x[1] for x in fields))
        for row in con.execute(f"SELECT * FROM {t} ORDER BY code LIMIT 5"):
            show(' | '.join(map(str,row)))
    rows=con.execute('SELECT * FROM merged ORDER BY code').fetchall()
    if name=='tokyo.db': original=rows
    if rows!=original: raise ValueError('merged mismatch')
    con.close()
show('\u5143DB\u306e\u7d50\u5408\u30d3\u30e5\u30fc\u3068\u7d50\u5408\u5f8cDB\u306e\u5b9f\u30c6\u30fc\u30d6\u30eb\u304c\u5168\u884c\u4e00\u81f4')
(out/'25-DB-Info.txt').write_text('\n'.join(report),encoding='utf-8-sig')
for name in ['tokyo.db','tokyo_merged.db','25-DB-Info.txt','tokyo_merged.csv','sources.txt']:
    log(f'\u4fdd\u5b58\u5b8c\u4e86 {name} {(out/name).stat().st_size} bytes')
log(f'\u6b63\u5e38\u7d42\u4e86 {n}\u4ef6  \u30ed\u30b0 {logfile}')
finished=True
'@
$payload = [Convert]::ToBase64String([Text.Encoding]::ASCII.GetBytes($program))
& $Python -u -X utf8 -c "import base64;exec(base64.b64decode('$payload'))" $dest $mode
if ($LASTEXITCODE -ne 0) { throw 'Tokyo processing failed.' }
