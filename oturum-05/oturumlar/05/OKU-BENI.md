# Oturum 5 | Çalışma Dosyası

Bugün tabloları elle çalıştırılan SQL dosyalarıyla değil, dbt adlı bir araçla kuracaksınız. dbt projesi deponuzun `dbt` klasöründe. Uygulamalarda projenin dosyalarına yazacaksınız: bir model dosyasına SELECT, bir YAML dosyasına test ya da ayar. Her uygulama aynı beş adımla yapılır:

1. Dosyayı soldaki gezginde açın.
2. Dosyadaki numaralı adımları (①, ②, ③) sırayla yapın. SQL dosyalarında yorum satırı `--` ile, YAML dosyalarında `#` ile başlar. Kalıplar bu dosyada, her uygulamanın altında.
3. Dosyayı Ctrl+S (Mac'te Cmd+S) ile kaydedin.
4. dbt terminalinde uygulamanın komutunu çalıştırın.
5. Çıktıyı okuyun ve kontrolü yapın.

## İki Terminal

| Terminal | Nasıl açılır | Buraya yazılanlar |
|---|---|---|
| dbt terminali | Hazırlığı yaptığınız terminal; `cd dbt` ile proje klasörüne geçer | `dbt-core` komutları, `git` komutları |
| DuckDB terminali | Yeni bir terminalde `make sql`; satırın başında `calisma D` görünür | SQL sorguları, `.read` ve `.quit` |

- Yeni terminal, terminal panelinin sağ üstündeki `+` işaretiyle açılır. Terminaller panelin sağındaki listede durur.
- dbt komutları yalnızca `dbt` klasöründe çalışır. `make` ve `bash` komutları depo kökünde çalışır: dbt terminalinde önce `cd ..` yazılır.
- Komut tireyle yazılır: `dbt-core`. Tiresiz `dbt` dbt'nin yeni sürümüdür ve yalnızca Blok 2'deki statik analiz denemesinde kullanılır.
- Codespace durup yeniden açıldıysa terminaller depo kökünde açılır: dbt terminalinde yeniden `cd dbt`, DuckDB terminalinde yeniden `make sql`.

## Hazırlık

Terminalde, depo kökünde:

```
make oturum N=05
bash oturumlar/05/hazirlik.sh
```

Son satır `HAZIR: bronze toplu ulaşım 34.241.461 satır, trafik bronze tablosunda Ocak 957.453 satır, dbt kataloğa bağlı` yazar. Hazırlık dört adımda çalışır: lab servislerine bakar, iki bronze tablosunu sınar ve eksikse dosyalardan yeniden kurar, dbt'nin bağlantı dosyasını yazar ve bağlantıyı dener. Bağlantı dosyası `~/.dbt/profiles.yml` ev klasörünüzdedir; lab kataloğunun şifresini taşıdığı için depoya girmez. Son satırda `EKSİK` görürseniz o satırı sohbete kopyalayın.

## Blok 1 | dbt İle Dönüşüm: Model, ref Ve Sıra

Amaç: silver ve gold tablolarını kuran SQL'leri, kurulma sırasını kendisi bulan bir projeye dönüştürmek.

- dbt, SQL dosyalarından tablo kuran bir komut satırı aracıdır. Her tablo için bir SQL dosyası yazılır; dbt dosyaları doğru sırayla DuckDB'de çalıştırır ve sonuçları lab kataloğuna yazar. Veriyi bir yerden bir yere taşımaz.
- Model: bir tablonun nasıl hesaplanacağını söyleyen tek bir SELECT. `CREATE TABLE` ve sondaki noktalı virgül yazılmaz: dbt SELECT'i kendi `CREATE TABLE ... AS ( ... )` ifadesinin içine yerleştirir.
- `{{ ref('toplu_ulasim') }}`: başka bir modelin tablosu. dbt her `ref`'ten bir bağ çıkarır ve okunan tabloyu önce kurar. Çift süslü parantezi dbt doldurur; DuckDB gerçek tablo adını görür.
- `{{ source('bronze', 'toplu_ulasim') }}`: dbt'nin kurmadığı, dışarıdan hazır gelen tablo. Kaynakların listesi `dbt/models/kaynaklar.yml` dosyasında.
- Bağ haritası: modellerin birbirini okuma ilişkisi. dbt bu haritaya DAG der ve sırayı ondan çıkarır.
- Tablo, SELECT'in sonucunu saklar. Görünüm (view) yalnızca SELECT'i saklar; her okunuşta SELECT çalışır. Seçim modelin ilk satırında yazar: `{{ config(materialized='view') }}`. Bu satır olmayan model tablo olur.

İlk dbt komutu. Terminalde proje klasörüne geçin:

```
cd dbt
```

dbt terminalinde iki modeli kurun; adlar bilerek ters sırada:

```
dbt-core run --select dim_hat toplu_ulasim
```

dbt önce silver toplu ulaşımı, sonra hat boyutunu kurar. Son satır `Done. PASS=2` yazar: iki model başarıyla kuruldu. dbt'nin çalıştırdığı SQL `dbt/target/run` klasöründe durur. Kurulan tabloya DuckDB terminalinde bakın:

```
SELECT * FROM lake.gold.dim_hat ORDER BY hat LIMIT 5;
```

**Uygulama 1: fact tablosu dbt modeli olarak (15 dakika)**

- Dosya: `dbt/models/gold/fact_hat_gunluk.sql`. Geçen pazartesinin iki ifadesi dosyanın başında yorum olarak durur.
- ① `CREATE TABLE`'daki SELECT'i, `SELECT` satırından `GROUP BY` satırına kadar, dosyanın sonuna kopyalayın. Satır başlarındaki iki tireyi (`--`) ve `GROUP BY` satırının sonundaki noktalı virgülü silin. Satırları seçip Ctrl+/ (Mac'te Cmd+/) tuşlarına basmak iki tireyi siler.
- ② `WHERE` satırını silin: model Ocak ile Şubat'ı birlikte okur.
- ③ `FROM` satırındaki tablo adının yerine silver modelinin `ref`'ini yazın. Kalıp, `dim_hat.sql` dosyasının `FROM` satırı:

```
from {{ ref('toplu_ulasim') }}
```

- Dosyayı kaydedin. Çalıştırma, dbt terminalinde:

```
dbt-core run --select fact_hat_gunluk hat_aylik
```

- Kontrol, DuckDB terminalinde:

```
.read oturumlar/05/u5_1_kontrol.sql
```

- Fact tablosu 49.877 satır ve 421.347.288 yolculuk taşımalı.
- Sohbete: kontrolün ikinci sorgusundaki en üst satır.
- İleri görev: `dbt-core run --select +hat_aylik`. Model adının önündeki `+`: bu model ve okuduğu bütün modeller. Kaç model kuruldu, hangi sırayla?

## Blok 2 | Artımlı Modeller Ve Statik Analiz

Amaç: her gece gelen yeni ölçümleri tabloyu baştan kurmadan eklemek ve geç gelen ölçümü düzeltmek.

- Tablo modeli her çalıştırmada bütün yanıt dosyalarını okur ve tabloyu baştan kurar. Artımlı model (incremental) ilk gece tabloyu kurar; sonraki gecelerde yalnızca tablodaki en son çekimden sonra gelen dosyaları okur.
- `{% if is_incremental() %}` ... `{% endif %}`: "tablo zaten var mı?" sorusu. Cevap evetse aradaki satır sorguya eklenir. `{{ this }}` modelin kendi tablosudur.
- Geç gelen ölçüm: aynı ölçüm (aynı saat, aynı sensör) ikinci çekimde düzeltilmiş değerle gelir. `unique_key=['DATE_TIME', 'GEOHASH']` bir ölçümü tanımlayan kolonlardır. `incremental_strategy='merge'`: anahtar tabloda varsa satır güncellenir, yoksa eklenir.
- Dört strateji: `append` yalnızca ekler, `merge` eşleşeni günceller ve yeniyi ekler, `delete+insert` eşleşeni siler ve gelenlerin hepsini ekler, `microbatch` zamanı günlere böler ve her günü ayrı işler.
- `var("gece")`: modelin hangi gecenin çekimine kadar okuyacağı; komut satırında `--vars` ile verilir. `--full-refresh` artımlı modeli baştan kurar.
- Statik analiz: SQL çalıştırılmadan okunur ve kolon ya da tip hatası veritabanına gidilmeden bulunur.

**Statik analiz denemesi (3 dakika)**

dbt terminalinde, tiresiz `dbt` ile:

```
dbt compile --static-analysis strict --project-dir ../oturumlar/05/statik
```

İki hata çıkar: `hat_toplam.sql` var olmayan bir kolonu okur, `hat_gun_sayisi.sql` tarih kolonunu `sum` ile toplar. İki dosya `oturumlar/05/statik/models` klasöründedir. İki dosyayı düzeltin ve komutu yeniden çalıştırın; son satır `Finished 'compile' successfully` yazar.

**Uygulama 2: trafik modelini artımlı yapmak (15 dakika)**

- Dosya: `dbt/models/silver/trafik_api.sql`
- ① `config`'in içine, `partitioned_by` satırının hemen üstüne üç satır yapıştırın. Kalıp:

```
    materialized='incremental',
    unique_key=['DATE_TIME', 'GEOHASH'],
    incremental_strategy='merge',
```

- ② `WHERE` satırının hemen altına `is_incremental()` bloğunu yapıştırın. Kalıp:

```
{% if is_incremental() %}
  and _cekim_zamani > (select max(_cekim_zamani) from {{ this }})
{% endif %}
```

- Dosyayı kaydedin. ③ Üç geceyi dbt terminalinde sırayla çalıştırın:

```
dbt-core run --select trafik_api --full-refresh --vars '{gece: "2024-02-02T01-10"}'
dbt-core run --select trafik_api --vars '{gece: "2024-02-03T01-10"}'
dbt-core run --select trafik_api --vars '{gece: "2024-02-04T01-10"}'
```

- Kontrol, her geceden sonra DuckDB terminalinde:

```
.read oturumlar/05/u5_2_kontrol.sql
```

- Sohbete: üçüncü geceden sonraki satır ve snapshot sayısı.
- İleri görev: üçüncü geceyi bir kez daha çalıştırıp snapshot sayısına bakın. Sonra `dbt-core run --select trafik_api --full-refresh` ile modeli baştan kurup satır sayısını karşılaştırın.

## Blok 3 | Veri Testleri, Unit Test Ve Model Sözleşmesi

Amaç: tablolardaki kusurları her çalıştırmada yakalayan testler yazmak ve hangi kusurun pipeline'ı durduracağına karar vermek.

- Pipeline: verinin kaynaktan rapora kadar geçtiği adımların zinciri.
- Veri testi hatalı satırları arayan bir SELECT'tir: satır dönmezse test geçer. Dört hazır test: `unique`, `not_null`, `accepted_values`, `relationships`. Testler YAML dosyasında kolonun altına yazılır.
- Kendi kuralınız için `tests` klasörüne bir SQL dosyası yazılır: tekil test.
- Önem derecesi (`severity`): `error` (varsayılan) ya da `warn`. `dbt-core build` modelleri kurar ve testlerini hemen ardından çalıştırır; `error` düzeyinde başarısız bir test, ona bağlı modelleri durdurur (SKIP).
- Unit test bir modelin kuralını elle yazılmış birkaç satırla sınar; gerçek veri okunmaz.
- Model sözleşmesi (contract) bir modelin kolonlarını ve tiplerini garanti eder; tutmazsa model kurulmaz.

Örnek komut, dbt terminalinde:

```
dbt-core test --select dim_hat toplu_ulasim
```

Son satır `Done. PASS=6 WARN=1 ERROR=0` yazar. WARN, ilçe kolonunun `not_null` testidir: 390.709 satır.

**Uygulama 3: kusur avı (15 dakika)**

- ① `dbt/models/gold/gold.yml`, fact tablosunun `hat` kolonu: her hat kodu hat boyutunda bulunsun. Kalıp hemen üstte, `gun` kolonunda. Beş satır kopyalanır; `to` ve `field` değişir:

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

- ③ `dbt/models/gold/gold.yml`: sözleşmenin iki satırını (`# config:` ve `#   contract: ...`) seçip Ctrl+/ (Mac'te Cmd+/) ile yorumdan çıkarın.
- Dosyaları kaydedin. Çalıştırma, dbt terminalinde:

```
dbt-core build --select fact_hat_gunluk trafik_api
```

- Build hata verirse hata tablosunu okuyun: hangi kolon, hangi tip, neden. Modeli düzeltin ve build'i yeniden çalıştırın.
- Sohbete: son build'in son satırındaki PASS, WARN ve ERROR sayıları.
- İleri görev: fact modelinde bir kolonun adını değiştirip build'i çalıştırın, sözleşmenin hatasını okuyun ve adı geri alın.

## Blok 4 | Veri Sözleşmesi, Tazelik, Hacim Ve Lineage

Amaç: tabloyu kullanan ekiple yapılan anlaşmanın maddelerini ölçmek ve bir sayının kaynağını izlemek.

- Veri sözleşmesi, tabloyu üreten ekip ile kullanan ekip arasındaki yazılı anlaşmadır: `oturumlar/05/veri_sozlesmesi.yml`. Her maddesi ya bir dbt kontrolüyle ölçülür ya da bir süreci tarif eder.
- Tazelik bir kaynağa en son ne zaman veri geldiğini, hacim ne kadar veri geldiğini ölçer.
- Lineage verinin soy ağacıdır: her tablonun ve her kolonun nereden geldiği. OpenLineage bu bilgiyi her araç için aynı biçimde yazan açık standarttır: her iş başladığında ve bittiğinde bir olay yazar; olay işi, çalıştırmayı ve okunan, yazılan tabloları taşır.

**Uygulama 4: tazelik, hacim ve kolon kökeni (20 dakika)**

- ① Tazelik. `dbt/models/kaynaklar.yml`, `trafik_dosyalari` kaynağının altındaki yorumun altına. `...` yerlerine sözleşmenin `tazelik` bölümündeki gün sayıları gelir (`veri_sozlesmesi.yml`). Kalıp:

```
          loaded_at_field: last_modified
          freshness:
            warn_after: {count: ..., period: day}
            error_after: {count: ..., period: day}
```

  Çalıştırma, dbt terminalinde:

```
dbt-core source freshness
```

  Kontrol, DuckDB terminalinde:

```
.read oturumlar/05/u5_4_kontrol.sql
```

- ② Hacim. Tabloyu birinci geceye döndürüp hacim testini çalıştırın, sonra kalan iki geceyi alıp testi yeniden çalıştırın. dbt terminalinde, sırayla:

```
dbt-core run --select trafik_api --full-refresh --vars '{gece: "2024-02-02T01-10"}'
dbt-core test --select trafik_saatlik_hacim
dbt-core run --select trafik_api
dbt-core test --select trafik_saatlik_hacim
```

  Bandın dışında kalan saatleri DuckDB terminalinde `u5_4_kontrol.sql` gösterir.

- ③ Kolonun kaynağı. Bütün projeyi kurup test edin, ardından olayları üretin. dbt terminalinde:

```
dbt-core build
/opt/lab/airflow/bin/python ../lab/lineage.py
```

  Dosya gezgininde `oturumlar/05/u5_4_kolon_kokeni.sql` dosyasını açın. Üst kısmı hazırdır. DuckDB terminalinde dosyayı bir kez çalıştırın:

```
.read oturumlar/05/u5_4_kolon_kokeni.sql
```

  Adım 1'in sonucundaki `kaynak_tablo` ve `kaynak_kolon` değerlerini Adım 2'deki `___` yerlerine yazın, kaydedin ve `.read`'i yeniden çalıştırın. Adım 3'ü ve Adım 4'ü de aynı şekilde, bir önceki adımın sonucuyla doldurun. Adım 4 doldurulana kadar `Table with name ___ does not exist` hatası görünür.

- Sohbete: tazeliğin sonucu, hacim testinin ilk sonucu ve zincirin sonundaki iki dosyanın adı.
- İleri görev: sözleşmenin `kalite` bölümüne araç sayısı için bir madde ekleyin: araç sayısı sıfırdan küçük olamaz. Maddeyi sınayan bir tekil testi `dbt/tests` klasörüne yazıp çalıştırın.

## Sık Görülen Hatalar

| Görülen hata | Nedeni | Ne yapılır |
|---|---|---|
| `No dbt_project.yml found at expected path` | Komut `dbt` klasörünün dışında | Önce `cd dbt` |
| `Could not find profile named 'lab'` | Hazırlığın bağlantı dosyası yok | Depo kökünde `bash oturumlar/05/hazirlik.sh` |
| `make: *** No rule to make target` | `make` komutu `dbt` klasöründe yazıldı | Önce `cd ..` |
| `Parser Error: syntax error at or near ")"` | Model dosyası boş ya da kaydedilmedi | SELECT yazılır, Ctrl+S |
| `Parser Error: syntax error at or near ";"` | Modelin sonunda noktalı virgül var | Noktalı virgül silinir |
| `Parser Error: syntax error at or near "{"` | `ref` tek süslü parantezle yazıldı | `{{ ref('toplu_ulasim') }}` |
| `expected token ',', got ...` | `config` satırlarından birinin sonunda virgül yok | Virgül eklenir |
| `Invalid value for '--vars': ... is not valid YAML` | Tırnaklar karıştı | Komut bu dosyadan kopyalanır |
| `Parsing Error ... Syntax error near line ...` | YAML girintisi bozuk | Satır, üstündeki kardeş satırla aynı hizaya getirilir; iki boşluk bir seviye |
| `This model has an enforced contract that failed` | Model sözleşmeye uymuyor | Hata tablosundaki kolon ve tip düzeltilir |

## Kapanış

Bugünkü dosyalarınızı deponuza gönderin. dbt terminalinde:

```
git add -A
git commit -m "dbt projesi"
git push
```

git komutları `dbt` klasöründen de bütün depoyu gönderir. Oturumdan sonra Codespace'i github.com/codespaces sayfasından durdurun.
