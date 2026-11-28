-- Plot 19: 17_crime_nationality_bar
SELECT nationality, SUM(arrested) AS total
    FROM crime_nationality WHERE year=2024 AND area='全国'
    GROUP BY nationality ORDER BY total DESC;
