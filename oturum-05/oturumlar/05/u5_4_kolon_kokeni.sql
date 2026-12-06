.pager off
-- Uygulama 4 ③: denetim sorusu. Aylık rapordaki 20.609.720 hangi dosyalardan geliyor?
-- Önce dbt terminalinde: dbt-core build, ardından /opt/lab/airflow/bin/python ../lab/lineage.py
-- Sonra DuckDB terminalinde: .read oturumlar/05/u5_4_kolon_kokeni.sql
-- Dosyanın üst kısmı hazır: olayları okur, iki görünüm ve iki makro kurar; değiştirilmez.
-- Sizin işiniz en alttaki üç sorgu: ___ yerlerini doldurun, kaydedin ve .read'i yeniden çalıştırın.
-- Sorgu 3 doldurulana kadar "Table with name ___ does not exist" hatası verir.

-- Olaylar: dbt'nin her model ve test için yazdığı başlangıç (START) ve bitiş (COMPLETE) olayları
CREATE OR REPLACE VIEW lineage_olay AS
SELECT * FROM read_json('dbt/target/openlineage.json', columns = {
    eventType: 'VARCHAR',
    eventTime: 'TIMESTAMPTZ',
    job: 'STRUCT(namespace VARCHAR, name VARCHAR)',
    inputs: 'STRUCT(namespace VARCHAR, name VARCHAR)[]',
    outputs: 'STRUCT(namespace VARCHAR, name VARCHAR, facets STRUCT(columnLineage STRUCT(fields MAP(VARCHAR, STRUCT(inputFields STRUCT(name VARCHAR, field VARCHAR)[])))))[]'
});

-- Tablo düzeyinde lineage: her iş hangi tabloları okudu, hangi tabloyu yazdı
SELECT job.name AS is, [g.name FOR g IN inputs] AS okudugu, [c.name FOR c IN outputs] AS yazdigi
FROM lineage_olay
WHERE eventType = 'COMPLETE'
ORDER BY eventTime;

-- Kolon düzeyinde lineage: her kolon hangi tablonun hangi kolonundan geliyor
CREATE OR REPLACE VIEW kolon_kokeni AS
WITH cikti AS (SELECT unnest(outputs) AS c FROM lineage_olay WHERE eventType = 'COMPLETE'),
     kolon AS (SELECT c.name AS tablo, unnest(map_entries(c.facets.columnLineage.fields)) AS k FROM cikti)
SELECT tablo, k.key AS kolon, g.name AS kaynak_tablo, g.field AS kaynak_kolon
FROM kolon, unnest(k.value.inputFields) AS t(g);

-- geriye(tablo, kolon): bir kolonun kaynağını zincir boyunca geriye doğru izler.
CREATE OR REPLACE MACRO geriye(bas_tablo, bas_kolon) AS TABLE
WITH RECURSIVE zincir(adim, tablo, kolon, kaynak_tablo, kaynak_kolon) AS (
    SELECT DISTINCT 1, tablo, kolon, kaynak_tablo, kaynak_kolon
    FROM kolon_kokeni WHERE tablo = bas_tablo AND kolon = bas_kolon
    UNION
    SELECT z.adim + 1, k.tablo, k.kolon, k.kaynak_tablo, k.kaynak_kolon
    FROM zincir AS z JOIN kolon_kokeni AS k ON k.tablo = z.kaynak_tablo AND k.kolon = z.kaynak_kolon
)
SELECT * FROM zincir ORDER BY adim;

-- ileriye(tablo, kolon): bir kolon değişirse etkilenen kolonları zincir boyunca ileriye doğru bulur.
CREATE OR REPLACE MACRO ileriye(bas_tablo, bas_kolon) AS TABLE
WITH RECURSIVE etki(adim, tablo, kolon) AS (
    SELECT DISTINCT 1, tablo, kolon
    FROM kolon_kokeni WHERE kaynak_tablo = bas_tablo AND kaynak_kolon = bas_kolon
    UNION
    SELECT e.adim + 1, k.tablo, k.kolon
    FROM etki AS e JOIN kolon_kokeni AS k ON k.kaynak_tablo = e.tablo AND k.kaynak_kolon = e.kolon
)
SELECT * FROM etki ORDER BY adim, tablo, kolon;

-- Sorgu 1: rapordaki sayı hangi tablonun hangi kolonunda duruyor? Başlangıç noktasını yazın.
SELECT * FROM geriye('___', '___');

-- Sorgu 2: silver'daki yolculuk kolonunun kuralı değişirse hangi modellerin hangi kolonları etkilenir?
-- Sorgu 1'in sonucundaki silver adımının tablo ve kolon adını yazın.
SELECT * FROM ileriye('___', '___');

-- Sorgu 3: zincirin sonundaki bronze tablosunun satırları hangi dosyalardan yüklendi? Tablonun adını yazın.
SELECT _kaynak_dosya, count(*) AS satir FROM ___ GROUP BY ALL ORDER BY ALL;
