-- Plot 21: A01_town
SELECT town, SUM(total) AS total FROM town_crime WHERE ward='荒川区' GROUP BY town ORDER BY total DESC;
