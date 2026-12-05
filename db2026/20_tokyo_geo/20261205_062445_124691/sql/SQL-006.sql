SELECT p.ward,p.population,g.latitude,g.longitude,g.n_points
FROM ward_population p LEFT JOIN
(SELECT ward,AVG(latitude) latitude,AVG(longitude) longitude,COUNT(*) n_points FROM town_coordinates GROUP BY ward) g
ON p.ward=g.ward;
