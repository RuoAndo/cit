-- 01 人口上位10自治体で都人口の何％を占めるか
SELECT city, population,
       ROUND(100.0 * SUM(population) OVER (ORDER BY population DESC, code)
             / SUM(population) OVER (), 2) AS cumulative_pct
FROM merged ORDER BY population DESC, code LIMIT 10;

-- 02 人口順位より人口密度順位が大きく上がる自治体はどこか
WITH r AS (
  SELECT city, density, RANK() OVER (ORDER BY population DESC) AS pop_rank,
         RANK() OVER (ORDER BY density DESC) AS density_rank
  FROM merged
)
SELECT *, pop_rank - density_rank AS rank_gain
FROM r ORDER BY rank_gain DESC, city LIMIT 5;

-- 03 23区と区外で年少人口と高齢者の割合はどう違うか
SELECT CASE WHEN code BETWEEN '13101' AND '13123' THEN '23区'
            ELSE '区外' END AS region,
       SUM(population) AS people,
       ROUND(100.0*SUM(young)/SUM(population),2) AS young_pct,
       ROUND(100.0*SUM(senior)/SUM(population),2) AS senior_pct
FROM merged GROUP BY region;

-- 04 高齢化率の自治体単純平均と都全体の率はどれだけ違うか
SELECT ROUND(AVG(100.0*senior/population),2) AS municipal_mean_pct,
       ROUND(100.0*SUM(senior)/SUM(population),2) AS tokyo_pct
FROM merged;

-- 05 年少人口100人当たりの高齢者が最も少ない自治体はどこか
SELECT city, young, senior, ROUND(100.0*senior/young,1) AS seniors_per_100
FROM merged WHERE young>0 ORDER BY 1.0*senior/young, code LIMIT 5;

-- 06 外国人人口の割合が都全体より何ポイント高いか
WITH t AS (SELECT 100.0*SUM(foreign_population)/SUM(population) AS pct FROM merged)
SELECT city, foreign_population,
       ROUND(100.0*foreign_population/population,2) AS foreign_pct,
       ROUND(100.0*foreign_population/population-t.pct,2) AS gap_pt
FROM merged CROSS JOIN t ORDER BY gap_pt DESC, code LIMIT 5;

-- 07 23区で1世帯当たり人員が最も少ない区と多い区はどこか
WITH w AS (SELECT city, persons_per_household AS size FROM merged
           WHERE code BETWEEN '13101' AND '13123')
SELECT * FROM w WHERE size IN ((SELECT MIN(size) FROM w),(SELECT MAX(size) FROM w))
ORDER BY size, city;

-- 08 人口が近いのに人口密度が大きく違う自治体の組はどこか
-- 大きい方の人口が小さい方の1.05倍以内の組を自己結合で抽出
SELECT a.city AS city_a, b.city AS city_b, a.population, b.population AS pop_b,
       ROUND(MAX(a.density,b.density)/MIN(a.density,b.density),2) AS density_ratio
FROM merged a JOIN merged b ON a.code<b.code AND a.year=b.year
WHERE MAX(a.population,b.population)<=1.05*MIN(a.population,b.population)
  AND MIN(a.density,b.density)>0
ORDER BY density_ratio DESC, a.code, b.code LIMIT 5;

-- 09 人口密度が低い順に4群に分けると高齢化率はどう変わるか
WITH q AS (SELECT *, NTILE(4) OVER (ORDER BY density,code) AS grp FROM merged)
SELECT grp, COUNT(*) AS cities, MIN(density) AS min_density, MAX(density) AS max_density,
       ROUND(100.0*SUM(senior)/SUM(population),2) AS senior_pct
FROM q GROUP BY grp ORDER BY grp;

-- 10 新宿区に年齢構成が近い自治体はどこか
-- 年齢3区分の構成比の差の絶対値を合計（ポイント）
WITH p AS (SELECT code, city, 100.0*young/population AS y,
           100.0*working_age/population AS w, 100.0*senior/population AS s FROM merged)
SELECT a.city, ROUND(ABS(a.y-b.y)+ABS(a.w-b.w)+ABS(a.s-b.s),3) AS distance_pt
FROM p a JOIN p b ON b.code='13104' AND a.code<>b.code
ORDER BY distance_pt, a.code LIMIT 5;
