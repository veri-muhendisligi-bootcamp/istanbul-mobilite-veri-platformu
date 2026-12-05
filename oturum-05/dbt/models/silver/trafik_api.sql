-- Trafik API'sinin yanıtları. Her satır bir sensörün (GEOHASH) bir saatlik ölçümü.
-- Uygulama 2: model şimdilik table; her çalıştırmada bütün yanıt dosyalarını okur ve tabloyu baştan kurar.
-- ① config'e üç ayar (kalıp: OKU-BENI.md):
--    incremental, anahtar DATE_TIME ve GEOHASH, merge
-- ② WHERE altına filtre: tablodaki son çekimden sonrakiler
-- Çalıştırma komutları oturumlar/05/OKU-BENI.md dosyasında.
{{ config(
    partitioned_by='month(DATE_TIME)',
    merge_update_condition='DBT_INTERNAL_SOURCE._cekim_zamani > DBT_INTERNAL_DEST._cekim_zamani'
) }}

with kayit as (
    select r.DATE_TIME::timestamp as DATE_TIME,
           r.GEOHASH,
           r.LATITUDE::double as LATITUDE,
           r.LONGITUDE::double as LONGITUDE,
           r.MINIMUM_SPEED::bigint as MINIMUM_SPEED,
           r.MAXIMUM_SPEED::bigint as MAXIMUM_SPEED,
           r.AVERAGE_SPEED::bigint as AVERAGE_SPEED,
           r.NUMBER_OF_VEHICLES::bigint as NUMBER_OF_VEHICLES,
           parse_filename(filename) as _kaynak_dosya,
           strptime(left(parse_filename(filename), 16), '%Y-%m-%dT%H-%M') as _cekim_zamani
    from (select unnest(result.records) as r, filename
          from {{ source('api', 'trafik_yanitlari') }})
)

select *
from kayit
where _cekim_zamani <= strptime('{{ var("gece") }}', '%Y-%m-%dT%H-%M')

qualify row_number() over (partition by DATE_TIME, GEOHASH
                           order by _cekim_zamani desc, _kaynak_dosya) = 1
