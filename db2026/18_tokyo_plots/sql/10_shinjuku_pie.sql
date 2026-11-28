-- Plot 12: 10_shinjuku_pie
SELECT nationality, SUM(population) AS total FROM foreign_long WHERE ward='新宿区' GROUP BY nationality;
