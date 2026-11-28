-- Plot 38: S08_missing_foreign
SELECT * FROM foreign_raw WHERE ward='新宿区' AND CAST(地域階層 AS INTEGER)=4;
