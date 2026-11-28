-- Plot 03: 03_crime_share
SELECT ward, category, SUM(count) AS total FROM crime_long GROUP BY ward, category;
