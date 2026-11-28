-- Plot 42: S12_pareto
SELECT nationality, SUM(population) AS total FROM foreign_long WHERE ward='新宿区' GROUP BY nationality ORDER BY total DESC;
