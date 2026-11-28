-- Plot 17: 15_foreign_loglog
SELECT nationality, SUM(population) AS total FROM foreign_long GROUP BY nationality HAVING SUM(population)>0 ORDER BY total DESC;
