SELECT town, category, SUM(count) AS total FROM crime_long WHERE ward='新宿区' GROUP BY town, category;
