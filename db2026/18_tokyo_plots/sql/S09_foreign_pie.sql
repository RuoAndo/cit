-- Plot 40: S09_foreign_pie
SELECT nationality, SUM(population) AS total FROM foreign_long WHERE ward='新宿区' GROUP BY nationality ORDER BY total DESC;
