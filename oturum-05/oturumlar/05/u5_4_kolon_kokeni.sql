.pager off
-- Uygulama 4 ③: bir kolonun kaynağını OpenLineage olaylarından izlemek.
-- Önce dbt terminalinde: dbt-core build, ardından /opt/lab/airflow/bin/python ../lab/lineage.py
-- Sonra DuckDB terminalinde: .read oturumlar/05/u5_4_kolon_kokeni.sql
-- Dosyanın üst kısmı hazır: olayları okur ve iki görünüm kurar; değiştirilmez.
-- Sizin işiniz en alttaki Adım 2, 3 ve 4: ___ yerlerini doldurmak. Her adımdan sonra dosya kaydedilir ve .read
-- yeniden çalıştırılır. Adım 4 doldurulana kadar "Table with name ___ does not exist" hatası verir.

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

-- Adım 1, hazır: hat_aylik görünümünün yolculuk kolonu nereden geliyor?
SELECT * FROM kolon_kokeni WHERE tablo = 'lake.gold.hat_aylik' AND kolon = 'yolculuk';

-- Adım 2: Adım 1'in sonucundaki kaynak_tablo ve kaynak_kolon değerlerini ___ yerlerine yazın.
SELECT * FROM kolon_kokeni WHERE tablo = '___' AND kolon = '___';

-- Adım 3: zincirin bir adım gerisi. Adım 2'nin sonucundaki kaynak_tablo ve kaynak_kolon değerlerini yazın.
SELECT * FROM kolon_kokeni WHERE tablo = '___' AND kolon = '___';

-- Adım 4: zincir bir bronze tablosunda biter. ___ yerine Adım 3'ün sonucundaki kaynak_tablo değerini yazın.
-- Sorgu, bronze tablosunun satırlarının hangi dosyadan yüklendiğini sayar.
SELECT _kaynak_dosya, count(*) AS satir FROM ___ GROUP BY ALL ORDER BY ALL;
