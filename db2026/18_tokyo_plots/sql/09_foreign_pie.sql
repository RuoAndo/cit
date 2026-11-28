-- Plot 11: 09_foreign_pie
SELECT nationality, SUM(population) AS total FROM foreign_long GROUP BY nationality ORDER BY total DESC;
