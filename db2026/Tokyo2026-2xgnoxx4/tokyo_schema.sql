CREATE TABLE age_foreign(code TEXT,year INTEGER,city TEXT,young INTEGER,working_age INTEGER,senior INTEGER,PRIMARY KEY(code,year));

CREATE TABLE age_japanese(code TEXT,year INTEGER,city TEXT,young INTEGER,working_age INTEGER,senior INTEGER,PRIMARY KEY(code,year));

CREATE TABLE age_total(code TEXT,year INTEGER,city TEXT,young INTEGER,working_age INTEGER,senior INTEGER,PRIMARY KEY(code,year));

CREATE TABLE geography(code TEXT,year INTEGER,city TEXT,area_km2 REAL,persons_per_household REAL,PRIMARY KEY(code,year));

CREATE TABLE population(code TEXT,year INTEGER,city TEXT,households INTEGER,population INTEGER,male INTEGER,female INTEGER,density REAL,PRIMARY KEY(code,year));

CREATE VIEW merged AS SELECT p.*,a.young,a.working_age,a.senior,
j.young+j.working_age+j.senior AS japanese_population,
f.young+f.working_age+f.senior AS foreign_population,
round(100.0*a.senior/p.population,2) AS senior_pct,
g.area_km2,g.persons_per_household
FROM population p JOIN age_total a USING(code,year)
JOIN age_japanese j USING(code,year)
JOIN age_foreign f USING(code,year)
JOIN geography g USING(code,year);
