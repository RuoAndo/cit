-- Plot 32: A14_arakawa_share
SELECT nationality, SUM(CASE WHEN ward='荒川区' THEN population ELSE 0 END) AS arakawa, SUM(population) AS total FROM foreign_long GROUP BY nationality HAVING SUM(population)>=1000;
