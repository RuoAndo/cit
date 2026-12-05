SELECT g.ward,p.population FROM ward_geo g LEFT JOIN ward_population p ON g.ward=p.ward;
