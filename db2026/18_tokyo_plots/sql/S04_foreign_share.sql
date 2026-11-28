-- Plot 41: S04_foreign_share
SELECT nationality, SUM(population) AS total FROM foreign_long WHERE ward='新宿区' GROUP BY nationality ORDER BY total DESC;
