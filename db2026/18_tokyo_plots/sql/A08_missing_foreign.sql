-- Plot 26: A08_missing_foreign
SELECT * FROM foreign_raw WHERE ward='荒川区' AND CAST(地域階層 AS INTEGER)=4;
