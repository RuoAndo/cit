CREATE TABLE merged(
  code TEXT,
  year INT,
  city TEXT,
  households INT,
  population INT,
  male INT,
  female INT,
  density REAL,
  young INT,
  working_age INT,
  senior INT,
  japanese_population,
  foreign_population,
  senior_pct,
  area_km2 REAL,
  persons_per_household REAL
);

CREATE UNIQUE INDEX merged_key ON merged(code,year);
