-- Plot 20: 18_crime_nationality_share
SELECT nationality, SUM(arrested) AS total
    FROM crime_nationality WHERE year=2024 AND area='全国'
    GROUP BY nationality ORDER BY total DESC;
