# Oturum 5 | Çalışma Dosyası

Bugün tabloları SQL dosyalarıyla değil, bir dbt projesiyle kuruyorsunuz. Proje deponuzun `dbt` klasöründe. Uygulamalarda projenin dosyalarına yazıyorsunuz: bir model dosyasına SELECT, bir YAML dosyasına test ya da ayar. Her uygulama aynı beş adımla yapılır:

1. Dosyayı soldaki gezginde açıyorsunuz.
2. Numaralı yorumların (①, ②) altına ya da yanına istenen satırları yazıyorsunuz. SQL dosyalarında yorum `--` ile, YAML dosyalarında `#` ile başlar. Kalıplar bu dosyada, her uygulamanın altında.
3. Dosyayı Ctrl+S (Mac'te Cmd+S) ile kaydediyorsunuz.
4. dbt terminalinde uygulamanın komutunu çalıştırıyorsunuz.
5. Çıktıyı okuyor ve kontrolü yapıyorsunuz.

## Üç Terminal

| Terminal | Nasıl açılır | Buraya yazılanlar |
|---|---|---|
| Terminal | VS Code'un terminali; depo kökünde açılır | `make`, `bash` ve `git` komutları |
| dbt terminali | Terminalde `cd dbt` | `dbt-core` ve `dbt` komutları, `lineage.py` |
| DuckDB | Yeni bir terminalde `make sql`; satırın başında `calisma D` görünür | SQL sorguları, `.read` ve `.quit` |

- Yeni terminal, terminal panelinin sağ üstündeki `+` işaretiyle açılır. Terminaller panelin sağındaki listede durur.
- Codespace durup yeniden açıldıysa terminaller depo kökünde açılır: dbt terminalinde yeniden `cd dbt`, DuckDB terminalinde yeniden `make sql`.
- dbt komutları `dbt` klasöründe çalışır. `dbt-core` lab kataloğuna yazan projeyi çalıştırır; `dbt` dbt'nin yeni sürümüdür (v2) ve yalnızca statik analiz denemesinde kullanılır.

## Hazırlık

Terminalde:

```
make oturum N=05
bash oturumlar/05/hazirlik.sh
```

Son satır `HAZIR: bronze toplu ulaşım 34.241.461 satır, trafik bronze tablosunda Ocak 957.453 satır, dbt kataloğa bağlı` yazar. Hazırlık dört adımda çalışır: lab servislerine bakar, iki bronze tablosunu sınar ve eksikse dosyalardan yeniden kurar, dbt'nin bağlantı dosyasını yazar ve bağlantıyı dener. Bağlantı dosyası `~/.dbt/profiles.yml` ev klasörünüzdedir; lab kataloğunun gizli anahtarını taşır ve depoya girmez. Son satırda `EKSİK` görürseniz o satırı sohbete kopyalıyorsunuz.

## Blok 1 | dbt İle Dönüşüm: Model, ref Ve DAG

Amaç: silver ve gold tablolarını kuran SQL'leri, kurulma sırasını kendisi bulan bir projeye dönüştürmek. dbt dönüşümün aracıdır: veriyi taşımaz, SQL'i veritabanında çalıştırır. Her tablo bir model dosyasıdır ve model tek bir SELECT'tir; `CREATE TABLE` yazılmaz. Modeller birbirine `ref` ile, dbt'nin kurmadığı tablolara (bronze) `source` ile bakar. dbt bu bağlardan bir grafik çıkarır (DAG) ve tabloları doğru sırayla kurar. Materyalizasyon SELECT'in neye dönüşeceğini söyler: görünüm (view), tablo (table) ya da artımlı model (incremental).

Örnek komutlar, dbt terminalinde:

```
dbt-core ls --resource-type model
dbt-core run --select +dim_hat
```

`+dim_hat`: hat boyutu ve bağlı olduğu bütün modeller. Son satır `Done. PASS=2` yazar. dbt'nin çalıştırdığı SQL `target/run` klasöründe, ayrıntılı kayıt `logs` klasöründe durur.

**Uygulama 1: fact tablosu dbt modeli olarak (15 dakika)**

- Dosya: `dbt/models/gold/fact_hat_gunluk.sql`
- ① Tek bir SELECT yazıyorsunuz: Ocak ve Şubat birlikte, `WHERE` yok. Kolonlar `gun`, `hat`, `yolculuk` ve `yolcu`; geçen pazartesinin sorgusu.
- ② `FROM` satırına tablo adının yerine silver modelinin `ref`'ini yazıyorsunuz.
- Kalıp (`dim_hat.sql`):

```
select line_name as hat,
       ...
from {{ ref('toplu_ulasim') }}
group by line_name
```

- Çalıştırma, dbt terminalinde: `dbt-core run --select fact_hat_gunluk+` (fact tablosu ve ona bağlı aylık hat görünümü)
- Kontrol, DuckDB'de: `.read oturumlar/05/u5_1_kontrol.sql`. Fact tablosu 49.877 satır ve 421.347.288 yolculuk taşımalı.
- Sohbete: kontrolün ikinci sorgusundaki en üst satır.
- İleri görev: `dbt-core ls --select +hat_aylik --resource-type model` çalıştırıp listeyi grafikle karşılaştırıyorsunuz.

## Blok 2 | Artımlı Modeller Ve Statik Analiz

Amaç: her gece gelen yeni ölçümleri tabloyu baştan kurmadan eklemek ve geç gelen ölçümü güncellemek. Artımlı model (incremental) ilk çalıştırmada tabloyu kurar, sonraki çalıştırmalarda yalnızca yeni satırları işler. `is_incremental()` bloğu yalnızca tablo varken sorguya eklenir; `{{ this }}` modelin kendi tablosudur. `unique_key` bir ölçümü tanımlayan kolonları, `incremental_strategy='merge'` yeni satırların tabloya `MERGE` ile işleneceğini söyler. Dört strateji: `append` (yalnızca ekler), `merge` (eşleşeni günceller, yeniyi ekler), `delete+insert` (eşleşeni siler, hepsini ekler), `microbatch` (zamanı dilimlere bölerek işler). `var("gece")` hangi gecenin çekimine kadar okunacağını söyler; `--full-refresh` modeli baştan kurar.

**Statik analiz denemesi (3 dakika)**

dbt terminalinde, tiresiz `dbt` ile:

```
dbt compile --static-analysis strict --project-dir ../oturumlar/05/statik
```

İki hata çıkar: `hat_toplam.sql` var olmayan bir kolonu okuyor, `hat_gun_sayisi.sql` tarih kolonunu `sum` ile topluyor. İki dosya `oturumlar/05/statik/models` klasöründedir. Düzeltip komutu yeniden çalıştırıyorsunuz; son satır `Finished 'compile' successfully` yazar.

**Uygulama 2: trafik modelini artımlı yapmak (15 dakika)**

- Dosya: `dbt/models/silver/trafik_api.sql`
- ① `config`'e üç ayar ekliyorsunuz. Kalıp:

```
{{ config(
    materialized='incremental',
    unique_key=['DATE_TIME', 'GEOHASH'],
    incremental_strategy='merge',
    partitioned_by='month(DATE_TIME)',
    merge_update_condition='DBT_INTERNAL_SOURCE._cekim_zamani > DBT_INTERNAL_DEST._cekim_zamani'
) }}
```

- ② `WHERE` satırının altına artımlı çalışmanın filtresini yazıyorsunuz. Kalıp:

```
where _cekim_zamani <= strptime('{{ var("gece") }}', '%Y-%m-%dT%H-%M')
{% if is_incremental() %}
  and _cekim_zamani > (select max(_cekim_zamani) from {{ this }})
{% endif %}
```

- Çalıştırma, dbt terminalinde, üç gece sırayla:

```
dbt-core run --select trafik_api --full-refresh --vars '{gece: "2024-02-02T01-10"}'
dbt-core run --select trafik_api --vars '{gece: "2024-02-03T01-10"}'
dbt-core run --select trafik_api --vars '{gece: "2024-02-04T01-10"}'
```

- Kontrol, her geceden sonra DuckDB'de: `.read oturumlar/05/u5_2_kontrol.sql`. Beklenen satırlar 56.426, 113.713 ve 114.462; snapshot 1, 2 ve 3.
- Sohbete: üçüncü geceden sonraki satır ve snapshot sayısı.
- İleri görev: üçüncü geceyi bir kez daha çalıştırıp snapshot sayısına bakıyorsunuz. Sonra `dbt-core run --select trafik_api --full-refresh` ile modeli baştan kurup satır sayısını karşılaştırıyorsunuz.

## Blok 3 | Veri Testleri, Unit Test Ve Model Sözleşmesi

Amaç: tablolardaki kusurları her çalıştırmada yakalayan testler yazmak ve hangi kusurun pipeline'ı durduracağına karar vermek. Veri testi hatalı satırları arayan bir SELECT'tir: satır dönmezse geçer. Dört hazır test: `unique`, `not_null`, `accepted_values`, `relationships`. Kendi kuralınız için `tests` klasörüne bir SQL dosyası yazarsınız (tekil test). Önem derecesi `error` (varsayılan) ya da `warn`. `dbt-core build` modelleri ve testleri DAG sırasıyla çalıştırır; `error` düzeyinde başarısız bir test sonraki modelleri durdurur (SKIP). Unit test bir modelin kuralını elle yazılmış birkaç satırla sınar. Model sözleşmesi (contract) bir modelin kolonlarını ve tiplerini garanti eder.

Örnek komut, dbt terminalinde:

```
dbt-core test --select dim_hat toplu_ulasim
```

Son satır `Done. PASS=6 WARN=1 ERROR=0` yazar. WARN, ilçe kolonunun `not_null` testidir: 390.709 satır.

**Uygulama 3: kusur avı (15 dakika)**

- ① `dbt/models/gold/gold.yml`, fact tablosunun `hat` kolonu: her hat kodu hat boyutunda bulunsun. Kalıp hemen üstte, `gun` kolonunda; `hat` kolonu için `to` ve `field` satırları değişir:

```
        data_tests:
          - relationships:
              arguments:
                to: ref('dim_tarih')
                field: gun
```

- ② `dbt/models/silver/trafik_api.yml`: bir ölçümü `DATE_TIME` ve `GEOHASH` birlikte tanımlar. Kalıp, yorumun altına:

```
    data_tests:
      - unique:
          arguments:
            column_name: "DATE_TIME || '-' || GEOHASH"
```

- ③ `dbt/models/silver/toplu_ulasim.yml`, unit test: `given` altına 14 Şubat için aynı satırı iki kez, `expect` altına beklenen tek satırı yazıyorsunuz. Kalıp 10 Ocak satırları; tarih `2024-02-14` olur.
- ④ `dbt/models/gold/gold.yml`: sözleşmenin iki satırını (`# config:` ve `#   contract: ...`) seçip Ctrl+/ (Mac'te Cmd+/) ile yorumdan çıkarıyorsunuz.
- Çalıştırma, dbt terminalinde:

```
dbt-core build --select fact_hat_gunluk trafik_api
dbt-core test --select toplu_ulasim
```

- Build hata verirse hata tablosunu okuyorsunuz: hangi kolon, hangi tip, neden. Modeli düzeltip build'i yeniden çalıştırıyorsunuz.
- Sohbete: son build'in son satırındaki PASS, WARN ve ERROR sayıları.
- İleri görev: fact modelinde bir kolonun adını değiştirip build'i çalıştırıyor, sözleşmenin hatasını okuyor ve adı geri alıyorsunuz.

## Blok 4 | Veri Sözleşmesi, Tazelik, Hacim Ve Lineage

Amaç: tabloyu kullanan ekiple yapılan anlaşmanın maddelerini ölçmek ve bir sayının kaynağını izlemek. Veri sözleşmesi üretici ile tüketici arasındaki yazılı anlaşmadır: `oturumlar/05/veri_sozlesmesi.yml`. Tazelik bir kaynağa en son ne zaman veri geldiğini, hacim ne kadar veri geldiğini ölçer. Lineage verinin soy ağacıdır. OpenLineage, lineage bilgisini her araç için aynı biçimde yazan açık standarttır: her iş çalıştığında bir başlangıç ve bir bitiş olayı yazar; olay işi, çalıştırmayı ve okunan, yazılan tabloları taşır.

**Uygulama 4: tazelik, hacim ve kolon kökeni (20 dakika)**

- ① Tazelik. `dbt/models/kaynaklar.yml`, `trafik_dosyalari` kaynağının altındaki yorumun altına. `...` yerlerine sözleşmenin `tazelik` bölümündeki gün sayıları gelir (`veri_sozlesmesi.yml`). Kalıp:

```
          loaded_at_field: last_modified
          freshness:
            warn_after: {count: ..., period: day}
            error_after: {count: ..., period: day}
```

  Çalıştırma, dbt terminalinde: `dbt-core source freshness`. Kontrol, DuckDB'de: `.read oturumlar/05/u5_4_kontrol.sql`.

- ② Hacim. Tabloyu birinci geceye döndürüp hacim testini çalıştırıyor, sonra kalan iki geceyi alıp testi yeniden çalıştırıyorsunuz:

```
dbt-core run --select trafik_api --full-refresh --vars '{gece: "2024-02-02T01-10"}'
dbt-core test --select trafik_saatlik_hacim
dbt-core run --select trafik_api
dbt-core test --select trafik_saatlik_hacim
```

  Bandın dışında kalan saatleri DuckDB'de `.read oturumlar/05/u5_4_kontrol.sql` gösterir.

- ③ Kolonun kaynağı. Bütün projeyi kurup test ediyor, ardından olayları üretiyorsunuz:

```
dbt-core build
/opt/lab/airflow/bin/python ../lab/lineage.py
```

  DuckDB'de `oturumlar/05/u5_4_kolon_kokeni.sql` dosyasını açıyor, Adım 2, 3 ve 4'teki `___` yerlerini bir önceki sorgunun sonucuyla dolduruyor, kaydediyor ve `.read oturumlar/05/u5_4_kolon_kokeni.sql` ile çalıştırıyorsunuz.

- Sohbete: tazeliğin sonucu, hacim testinin ilk sonucu ve zincirin sonundaki iki dosyanın adı.
- İleri görev: sözleşmenin `kalite` bölümüne araç sayısı için bir madde ekliyorsunuz: araç sayısı sıfırdan küçük olamaz. Maddeyi sınayan bir tekil testi `dbt/tests` klasörüne yazıp çalıştırıyorsunuz.

## Sık Görülen Hatalar

| Ne görüyorsunuz | Nedeni | Ne yapıyorsunuz |
|---|---|---|
| `No dbt_project.yml found at expected path` | Komut `dbt` klasörünün dışında | Önce `cd dbt` |
| `Could not find profile named 'lab'` | Hazırlığın bağlantı dosyası yok | Depo kökünde `bash oturumlar/05/hazirlik.sh` |
| `Parser Error: syntax error at or near ")"` | Model dosyası boş ya da kaydedilmedi | SELECT yazılır, Ctrl+S |
| `Parser Error: syntax error at or near "{"` | `ref` tek süslü parantezle yazıldı | `{{ ref('toplu_ulasim') }}` |
| `expected token ',', got ...` | `config` satırlarından birinin sonunda virgül yok | Virgül eklenir |
| `Invalid value for '--vars': ... is not valid YAML` | Tırnaklar karıştı | Komut bu dosyadan kopyalanır |
| `Parsing Error ... Syntax error near line ...` | YAML girintisi bozuk | Satır, üstündeki kardeş satırla aynı hizaya getirilir; iki boşluk bir seviye |
| `This model has an enforced contract that failed` | Model sözleşmeye uymuyor | Hata tablosundaki kolon ve tip düzeltilir |

## Kapanış

Bugünkü dosyalarınızı deponuza gönderiyorsunuz. Terminalde, depo kökünde:

```
git add -A
git commit -m "dbt projesi"
git push
```

Oturumdan sonra Codespace'i github.com/codespaces sayfasından durduruyorsunuz.
