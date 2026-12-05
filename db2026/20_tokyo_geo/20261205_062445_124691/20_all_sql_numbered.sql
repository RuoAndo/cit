-- SQL-001 | tokyo.db
SELECT * FROM crime;

-- SQL-002 | tokyo.db
SELECT * FROM foreign_population;

-- SQL-003 | tokyo.db
SELECT * FROM aed;

-- SQL-004 | tokyo_geo.db
SELECT c.ward,c.town,c.town_key,g.latitude,g.longitude,c.total,g.source
FROM town_crime c LEFT JOIN town_coordinates g
ON c.ward=g.ward AND c.town_key=g.town_key;

-- SQL-005 | tokyo_geo.db
SELECT ward, COUNT(*) AS towns, COUNT(latitude) AS matched,
ROUND(100.0*COUNT(latitude)/COUNT(*),2) AS match_pct
FROM crime_geo GROUP BY ward ORDER BY ward;

-- SQL-006 | tokyo_geo.db
SELECT p.ward,p.population,g.latitude,g.longitude,g.n_points
FROM ward_population p LEFT JOIN
(SELECT ward,AVG(latitude) latitude,AVG(longitude) longitude,COUNT(*) n_points FROM town_coordinates GROUP BY ward) g
ON p.ward=g.ward;

-- SQL-007 | tokyo_geo.db
SELECT * FROM crime_geo WHERE latitude IS NOT NULL;

-- SQL-008 | tokyo_geo.db
SELECT * FROM crime_geo WHERE latitude IS NOT NULL AND ward='新宿区';

-- SQL-009 | tokyo_geo.db
SELECT * FROM crime_geo WHERE latitude IS NOT NULL AND ward='荒川区';

-- SQL-010 | tokyo_geo.db
SELECT * FROM foreign_geo WHERE latitude IS NOT NULL;

-- SQL-011 | tokyo_geo.db
SELECT latitude,longitude FROM aed_geo WHERE latitude BETWEEN 35.4 AND 36 AND longitude BETWEEN 138.8 AND 140.1;