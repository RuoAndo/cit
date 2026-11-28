-- Plot 05: 05_entropy
SELECT ward, category, SUM(count) AS total FROM crime_long GROUP BY ward, category;
