SELECT ward, town, latitude, longitude, total FROM crime_geo WHERE latitude IS NOT NULL AND longitude IS NOT NULL AND total IS NOT NULL AND ward IN ('新宿区','荒川区');
