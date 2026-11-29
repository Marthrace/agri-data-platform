INSERT INTO raw.wfp_prices
  (date, admin1, admin2, market, market_id, latitude, longitude, category, commodity,
   commodity_id, unit, priceflag, pricetype, currency, price, usdprice, _source_file)
VALUES
 ('2022-05-15','ASHANTI','KUMASI','Kumasi','1','6.69','-1.62','cereals and tubers','Maize','1','KG','actual','Retail','GHS','abc','0.5','corrupted_test.csv'),
 ('2022-05-15','ASHANTI','KUMASI','Kumasi','1','6.69','-1.62','cereals and tubers','Maize','1','KG','actual','Retail','GHS','','0.5','corrupted_test.csv'),
 ('2022-05-15','ASHANTI','KUMASI','Kumasi','1','6.69','-1.62','cereals and tubers','Maize','1','KG','actual','Retail','GHS','5000','0.5','corrupted_test.csv');