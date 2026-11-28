-- Plot 27: A02_foreign
SELECT nationality, SUM(population) AS total FROM foreign_long WHERE ward='荒川区' GROUP BY nationality ORDER BY total DESC;
