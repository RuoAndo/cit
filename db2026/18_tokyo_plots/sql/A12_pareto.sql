-- Plot 30: A12_pareto
SELECT nationality, SUM(population) AS total FROM foreign_long WHERE ward='荒川区' GROUP BY nationality ORDER BY total DESC;
