-- JOINを含む実行SQL一覧  5文

-- [0325] tokyo.db | 結合件数の確認 | JOIN句 1個
SELECT count(*) FROM population
JOIN age_total USING(code,year);

-- [0326] tokyo.db | 結合件数の確認 | JOIN句 2個
SELECT count(*) FROM population
JOIN age_total USING(code,year)
JOIN age_japanese USING(code,year);

-- [0327] tokyo.db | 結合件数の確認 | JOIN句 3個
SELECT count(*) FROM population
JOIN age_total USING(code,year)
JOIN age_japanese USING(code,year)
JOIN age_foreign USING(code,year);

-- [0328] tokyo.db | 結合件数の確認 | JOIN句 4個
SELECT count(*) FROM population
JOIN age_total USING(code,year)
JOIN age_japanese USING(code,year)
JOIN age_foreign USING(code,year)
JOIN geography USING(code,year);

-- [0329] tokyo.db | ビュー定義 | JOIN句 4個
CREATE VIEW merged AS SELECT p.*,a.young,a.working_age,a.senior,
j.young+j.working_age+j.senior AS japanese_population,
f.young+f.working_age+f.senior AS foreign_population,
round(100.0*a.senior/p.population,2) AS senior_pct,
g.area_km2,g.persons_per_household
FROM population p
JOIN age_total a USING(code,year)
JOIN age_japanese j USING(code,year)
JOIN age_foreign f USING(code,year)
JOIN geography g USING(code,year);
