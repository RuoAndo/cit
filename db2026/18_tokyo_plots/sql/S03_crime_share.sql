-- Plot 35: S03_crime_share
SELECT category, SUM(count) AS total FROM crime_long WHERE ward='新宿区' GROUP BY category ORDER BY total DESC;
