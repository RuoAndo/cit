SELECT ward, COUNT(*) AS towns, COUNT(latitude) AS matched,
ROUND(100.0*COUNT(latitude)/COUNT(*),2) AS match_pct
FROM crime_geo GROUP BY ward ORDER BY ward;
