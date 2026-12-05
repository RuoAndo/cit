SELECT c.* FROM town_crime c LEFT JOIN town_geo g ON c.ward=g.ward AND c.town_key=g.town_key WHERE g.town_id IS NULL;
