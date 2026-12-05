.pager off
-- Uygulama 1'in kontrolü. DuckDB'de: .read oturumlar/05/u5_1_kontrol.sql
-- Fact tablosu iki ayı birlikte taşır: 49.877 satır ve 421.347.288 yolculuk.
SELECT count(*) AS satir, sum(yolculuk) AS yolculuk FROM lake.gold.fact_hat_gunluk;

-- Metriğin tek tanımı: en çok yolculuğun olduğu üç hat ve ay
SELECT * FROM lake.gold.hat_aylik ORDER BY yolculuk DESC LIMIT 3;
