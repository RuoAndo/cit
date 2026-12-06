SELECT latitude, longitude, COUNT(*) AS records FROM aed_geo WHERE latitude IS NOT NULL AND longitude IS NOT NULL GROUP BY latitude, longitude;
