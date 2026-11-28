-- Plot 28: A09_foreign_pie
SELECT nationality, SUM(population) AS total FROM foreign_long WHERE ward='荒川区' GROUP BY nationality ORDER BY total DESC;
