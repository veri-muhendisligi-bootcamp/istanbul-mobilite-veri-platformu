.pager off
-- Uygulama 4 ① ve ②'nin kontrolü. DuckDB'de: .read oturumlar/05/u5_4_kontrol.sql
-- ① Kaynak tazeliği: dbt-core source freshness her kaynağın son yükleme zamanını target/sources.json dosyasına yazar.
SELECT r.unique_id AS kaynak, r.status AS durum, r.max_loaded_at AS son_yukleme,
       round(r.max_loaded_at_time_ago_in_s / 86400, 1) AS kac_gun_once
FROM (SELECT unnest(results) AS r FROM read_json('dbt/target/sources.json'))
ORDER BY kaynak;

-- ② Hacim bandı: bandın dışında kalan ölçüm saatleri. Sorgu tests/trafik_saatlik_hacim.sql dosyasındaki testle aynı.
SELECT DATE_TIME, count(*) AS kayit
FROM lake.silver.trafik_api
GROUP BY DATE_TIME
HAVING count(*) NOT BETWEEN 2200 AND 2500
ORDER BY DATE_TIME;
