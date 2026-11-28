SELECT nationality, SUM(population) AS total FROM foreign_long GROUP BY nationality ORDER BY total DESC;
