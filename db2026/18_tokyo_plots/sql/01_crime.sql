-- Plot 01: 01_crime
SELECT ward, SUM(total) AS total FROM town_crime GROUP BY ward ORDER BY total DESC;
