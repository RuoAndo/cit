-- SQL-001 / 図 None / OK
SELECT name FROM sqlite_master WHERE type='table' ORDER BY name;

-- SQL-002 / 図 1 / OK
SELECT ward, town, latitude, longitude, total FROM crime_geo WHERE latitude IS NOT NULL AND longitude IS NOT NULL AND total IS NOT NULL;

-- SQL-003 / 図 2 / OK
SELECT ward, town, latitude, longitude, total FROM crime_geo WHERE latitude IS NOT NULL AND longitude IS NOT NULL AND total IS NOT NULL;

-- SQL-004 / 図 3 / OK
SELECT ward, town, latitude, longitude, total FROM crime_geo WHERE latitude IS NOT NULL AND longitude IS NOT NULL AND total IS NOT NULL;

-- SQL-005 / 図 4 / OK
SELECT ward, town, latitude, longitude, total FROM crime_geo WHERE latitude IS NOT NULL AND longitude IS NOT NULL AND total IS NOT NULL AND ward='新宿区';

-- SQL-006 / 図 5 / OK
SELECT ward, town, latitude, longitude, total FROM crime_geo WHERE latitude IS NOT NULL AND longitude IS NOT NULL AND total IS NOT NULL AND ward='荒川区';

-- SQL-007 / 図 6 / OK
SELECT ward, town, latitude, longitude, total FROM crime_geo WHERE latitude IS NOT NULL AND longitude IS NOT NULL AND total IS NOT NULL AND ward IN ('新宿区','荒川区');

-- SQL-008 / 図 7 / OK
SELECT ward, town, latitude, longitude, total FROM crime_geo WHERE latitude IS NOT NULL AND longitude IS NOT NULL AND total IS NOT NULL;

-- SQL-009 / 図 8 / OK
SELECT ward, town, latitude, longitude, total FROM crime_geo WHERE latitude IS NOT NULL AND longitude IS NOT NULL AND total IS NOT NULL AND ward='新宿区';

-- SQL-010 / 図 9 / OK
SELECT ward, town, latitude, longitude, total FROM crime_geo WHERE latitude IS NOT NULL AND longitude IS NOT NULL AND total IS NOT NULL AND ward='荒川区';

-- SQL-011 / 図 10 / OK
SELECT ward, latitude, longitude, population FROM foreign_geo WHERE latitude IS NOT NULL AND longitude IS NOT NULL AND population IS NOT NULL;

-- SQL-012 / 図 11 / OK
SELECT ward, latitude, longitude, population FROM foreign_geo WHERE latitude IS NOT NULL AND longitude IS NOT NULL AND population IS NOT NULL;

-- SQL-013 / 図 12 / OK
SELECT latitude, longitude, COUNT(*) AS records FROM aed_geo WHERE latitude IS NOT NULL AND longitude IS NOT NULL GROUP BY latitude, longitude;

-- SQL-014 / 図 13 / OK
SELECT latitude, longitude, COUNT(*) AS records FROM aed_geo WHERE latitude IS NOT NULL AND longitude IS NOT NULL GROUP BY latitude, longitude;
