.pager off
-- Uygulama 2'nin kontrolü. Her geceden sonra DuckDB'de: .read oturumlar/05/u5_2_kontrol.sql
-- Tablodaki satır ve araç sayısı, en son çekim ve tablonun snapshot sayısı
SELECT count(*) AS satir, sum(NUMBER_OF_VEHICLES) AS arac, max(_cekim_zamani) AS son_cekim,
       (SELECT count(*) FROM iceberg_snapshots('lake.silver.trafik_api')) AS snapshot
FROM lake.silver.trafik_api;

-- Satırlar hangi çekimden geliyor: her ölçüm gününün satırları çekim zamanına göre
SELECT DATE_TIME::DATE AS gun, _cekim_zamani, count(*) AS satir
FROM lake.silver.trafik_api
GROUP BY ALL
ORDER BY ALL;
