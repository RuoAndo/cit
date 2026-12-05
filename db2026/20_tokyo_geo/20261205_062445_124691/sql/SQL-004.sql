SELECT c.ward,c.town,c.town_key,g.latitude,g.longitude,c.total,g.source
FROM town_crime c LEFT JOIN town_coordinates g
ON c.ward=g.ward AND c.town_key=g.town_key;
