.pager off
-- Uygulama 4 ③: bir kolonun kaynağını OpenLineage olaylarından izlemek. DuckDB'de:
-- .read oturumlar/05/u5_4_kolon_kokeni.sql
-- Önce dbt klasöründe: dbt-core build ve /opt/lab/airflow/bin/python ../lab/lineage.py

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

-- Adım 1: hat_aylik tablosunun yolculuk kolonu nereden geliyor?
SELECT * FROM kolon_kokeni WHERE tablo = 'lake.gold.hat_aylik' AND kolon = 'yolculuk';

-- Adım 2: bir önceki sonucun kaynak tablosunu ve kaynak kolonunu ___ yerlerine yazın.
SELECT * FROM kolon_kokeni WHERE tablo = '___' AND kolon = '___';

-- Adım 3: zincirin bir adım gerisi. Kaynak tablo ve kolon yine bir önceki sonuçtan gelir.
SELECT * FROM kolon_kokeni WHERE tablo = '___' AND kolon = '___';

-- Adım 4: zincir bir bronze tablosunda biter. Bronze tablosunun her satırı hangi dosyadan yüklendiğini taşır:
-- ___ yerine Adım 3'ün kaynak tablosunu yazın.
SELECT _kaynak_dosya, count(*) AS satir FROM ___ GROUP BY ALL ORDER BY ALL;
