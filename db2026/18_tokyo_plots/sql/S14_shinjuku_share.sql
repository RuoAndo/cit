-- Plot 44: S14_shinjuku_share
SELECT nationality, SUM(CASE WHEN ward='新宿区' THEN population ELSE 0 END) AS shinjuku, SUM(population) AS total FROM foreign_long GROUP BY nationality HAVING SUM(population)>=1000;
