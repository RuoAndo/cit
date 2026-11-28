-- Plot 33: S01_town
SELECT town, SUM(total) AS total FROM town_crime WHERE ward='新宿区' GROUP BY town ORDER BY total DESC;
