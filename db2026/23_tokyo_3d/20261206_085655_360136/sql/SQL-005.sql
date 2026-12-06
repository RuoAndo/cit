SELECT ward, town, latitude, longitude, total FROM crime_geo WHERE latitude IS NOT NULL AND longitude IS NOT NULL AND total IS NOT NULL AND ward='新宿区';
