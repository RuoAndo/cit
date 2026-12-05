-- SQL-001 | tokyo.db
SELECT * FROM crime;

-- SQL-002 | tokyo.db
SELECT * FROM foreign_population;

-- SQL-003 | tokyo.db
SELECT * FROM aed;

-- SQL-004 | tokyo_gis.db
SELECT g.town_id,g.ward,g.town_key,g.area_km2,g.latitude,g.longitude,c.total AS crime_count,c.entropy,CASE WHEN c.total>=0 THEN c.total/NULLIF(g.area_km2,0) END AS crime_density FROM town_geo g LEFT JOIN town_crime c ON g.ward=c.ward AND g.town_key=c.town_key;

-- SQL-005 | tokyo_gis.db
SELECT c.* FROM town_crime c LEFT JOIN town_geo g ON c.ward=g.ward AND c.town_key=g.town_key WHERE g.town_id IS NULL;

-- SQL-006 | tokyo_gis.db
SELECT g.ward,p.population FROM ward_geo g LEFT JOIN ward_population p ON g.ward=p.ward;

-- SQL-007 | tokyo_gis.db
SELECT source_id,target_id,shared_boundary_m FROM town_neighbors;