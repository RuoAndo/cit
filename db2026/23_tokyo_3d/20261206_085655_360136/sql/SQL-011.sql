SELECT ward, latitude, longitude, population FROM foreign_geo WHERE latitude IS NOT NULL AND longitude IS NOT NULL AND population IS NOT NULL;
