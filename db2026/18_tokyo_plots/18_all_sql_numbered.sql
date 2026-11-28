-- 18: 全分析SQL実行履歴（実行順、重複を含む）
-- memory はNotebook内の正規化テーブルを参照します。
-- pandas内部のCREATE/INSERT等は対象外です。

-- SQL-001 ｜ tokyo.db ｜ 図: なし
-- 成功 / 4 行 / 0.005 秒
SELECT name
    FROM sqlite_master
    WHERE type = 'table'
    ORDER BY name;

-- SQL-002 ｜ tokyo.db ｜ 図: なし
-- 成功 / 10 行 / 0.011 秒
SELECT *
    FROM crime
    LIMIT 10;

-- SQL-003 ｜ tokyo.db ｜ 図: なし
-- 成功 / 1 行 / 0.010 秒
SELECT COUNT(*) AS total
    FROM crime;

-- SQL-004 ｜ tokyo.db ｜ 図: なし
-- 成功 / 20 行 / 0.042 秒
SELECT *
    FROM foreign_population
    LIMIT 20;

-- SQL-005 ｜ tokyo.db ｜ 図: なし
-- 成功 / 10 行 / 0.011 秒
SELECT *
    FROM aed
    LIMIT 10;

-- SQL-006 ｜ tokyo.db ｜ 図: なし
-- 成功 / 38 行 / 0.008 秒
PRAGMA table_info(crime);

-- SQL-007 ｜ tokyo.db ｜ 図: No. 08
-- 成功 / 5254 行 / 0.219 秒
SELECT * FROM crime;

-- SQL-008 ｜ tokyo.db ｜ 図: No. 09
-- 成功 / 70 行 / 0.031 秒
SELECT * FROM foreign_population;

-- SQL-009 ｜ tokyo.db ｜ 図: No. 07, No. 10
-- 成功 / 256 行 / 0.020 秒
SELECT * FROM aed;

-- SQL-010 ｜ memory ｜ 図: No. 01
-- 成功 / 23 行 / 0.004 秒
SELECT ward, SUM(total) AS total FROM town_crime GROUP BY ward ORDER BY total DESC;

-- SQL-011 ｜ memory ｜ 図: No. 02
-- 成功 / 15 行 / 0.009 秒
SELECT nationality, SUM(population) AS total FROM foreign_long GROUP BY nationality ORDER BY total DESC LIMIT 15;

-- SQL-012 ｜ memory ｜ 図: No. 03, No. 05
-- 成功 / 115 行 / 0.031 秒
SELECT ward, category, SUM(count) AS total FROM crime_long GROUP BY ward, category;

-- SQL-013 ｜ memory ｜ 図: No. 04
-- 成功 / 4531 行 / 0.046 秒
SELECT ward, nationality, population FROM foreign_long;

-- SQL-014 ｜ memory ｜ 図: No. 06
-- 成功 / 15 行 / 0.005 秒
SELECT town, total FROM town_crime ORDER BY total DESC LIMIT 15;

-- SQL-015 ｜ memory ｜ 図: No. 11
-- 成功 / 197 行 / 0.009 秒
SELECT nationality, SUM(population) AS total FROM foreign_long GROUP BY nationality ORDER BY total DESC;

-- SQL-016 ｜ memory ｜ 図: No. 12
-- 成功 / 197 行 / 0.004 秒
SELECT nationality, SUM(population) AS total FROM foreign_long WHERE ward='新宿区' GROUP BY nationality;

-- SQL-017 ｜ memory ｜ 図: No. 13
-- 成功 / 4531 行 / 0.020 秒
SELECT ward, nationality, population FROM foreign_long;

-- SQL-018 ｜ memory ｜ 図: No. 14, No. 17
-- 成功 / 187 行 / 0.014 秒
SELECT nationality, SUM(population) AS total FROM foreign_long GROUP BY nationality HAVING SUM(population)>0 ORDER BY total DESC;

-- SQL-019 ｜ memory ｜ 図: No. 15, No. 16
-- 成功 / 4531 行 / 0.016 秒
SELECT ward, nationality, population FROM foreign_long;

-- SQL-020 ｜ memory ｜ 図: No. 18, No. 19, No. 20
-- 成功 / 6 行 / 0.003 秒
SELECT nationality, SUM(arrested) AS total
    FROM crime_nationality WHERE year=2024 AND area='全国'
    GROUP BY nationality ORDER BY total DESC;

-- SQL-021 ｜ memory ｜ 図: No. 21, No. 22
-- 成功 / 52 行 / 0.003 秒
SELECT town, SUM(total) AS total FROM town_crime WHERE ward='荒川区' GROUP BY town ORDER BY total DESC;

-- SQL-022 ｜ memory ｜ 図: No. 23
-- 成功 / 5 行 / 0.005 秒
SELECT category, SUM(count) AS total FROM crime_long WHERE ward='荒川区' GROUP BY category ORDER BY total DESC;

-- SQL-023 ｜ memory ｜ 図: No. 24
-- 成功 / 260 行 / 0.004 秒
SELECT town, category, SUM(count) AS total FROM crime_long WHERE ward='荒川区' GROUP BY town, category;

-- SQL-024 ｜ memory ｜ 図: No. 25
-- 成功 / 54 行 / 0.007 秒
SELECT * FROM crime_raw WHERE ward='荒川区';

-- SQL-025 ｜ memory ｜ 図: No. 26
-- 成功 / 1 行 / 0.029 秒
SELECT * FROM foreign_raw WHERE ward='荒川区' AND CAST(地域階層 AS INTEGER)=4;

-- SQL-026 ｜ memory ｜ 図: No. 27, No. 28, No. 29, No. 30, No. 31
-- 成功 / 197 行 / 0.002 秒
SELECT nationality, SUM(population) AS total FROM foreign_long WHERE ward='荒川区' GROUP BY nationality ORDER BY total DESC;

-- SQL-027 ｜ memory ｜ 図: No. 32
-- 成功 / 30 行 / 0.009 秒
SELECT nationality, SUM(CASE WHEN ward='荒川区' THEN population ELSE 0 END) AS arakawa, SUM(population) AS total FROM foreign_long GROUP BY nationality HAVING SUM(population)>=1000;

-- SQL-028 ｜ memory ｜ 図: No. 33, No. 34
-- 成功 / 148 行 / 0.003 秒
SELECT town, SUM(total) AS total FROM town_crime WHERE ward='新宿区' GROUP BY town ORDER BY total DESC;

-- SQL-029 ｜ memory ｜ 図: No. 35
-- 成功 / 5 行 / 0.007 秒
SELECT category, SUM(count) AS total FROM crime_long WHERE ward='新宿区' GROUP BY category ORDER BY total DESC;

-- SQL-030 ｜ memory ｜ 図: No. 36
-- 成功 / 740 行 / 0.007 秒
SELECT town, category, SUM(count) AS total FROM crime_long WHERE ward='新宿区' GROUP BY town, category;

-- SQL-031 ｜ memory ｜ 図: No. 37
-- 成功 / 150 行 / 0.013 秒
SELECT * FROM crime_raw WHERE ward='新宿区';

-- SQL-032 ｜ memory ｜ 図: No. 38
-- 成功 / 1 行 / 0.032 秒
SELECT * FROM foreign_raw WHERE ward='新宿区' AND CAST(地域階層 AS INTEGER)=4;

-- SQL-033 ｜ memory ｜ 図: No. 39, No. 40, No. 41, No. 42, No. 43
-- 成功 / 197 行 / 0.029 秒
SELECT nationality, SUM(population) AS total FROM foreign_long WHERE ward='新宿区' GROUP BY nationality ORDER BY total DESC;

-- SQL-034 ｜ memory ｜ 図: No. 44
-- 成功 / 30 行 / 0.006 秒
SELECT nationality, SUM(CASE WHEN ward='新宿区' THEN population ELSE 0 END) AS shinjuku, SUM(population) AS total FROM foreign_long GROUP BY nationality HAVING SUM(population)>=1000;
