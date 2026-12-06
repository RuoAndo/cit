-- SQL-001
SELECT ward, town, longitude, latitude, total
FROM crime_geo
WHERE longitude IS NOT NULL AND latitude IS NOT NULL AND total IS NOT NULL
ORDER BY ward, town, longitude, latitude, total;