-- Plot 23: A03_crime_share
SELECT category, SUM(count) AS total FROM crime_long WHERE ward='荒川区' GROUP BY category ORDER BY total DESC;
