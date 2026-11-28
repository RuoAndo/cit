-- Plot 24: A05_entropy
SELECT town, category, SUM(count) AS total FROM crime_long WHERE ward='荒川区' GROUP BY town, category;
