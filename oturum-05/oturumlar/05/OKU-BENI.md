# Oturum 5 | Çalışma Dosyası

Bugün tabloları elle çalıştırılan SQL dosyalarıyla değil, dbt adlı bir araçla kuracaksınız. dbt projesi deponuzun `dbt` klasöründe. Uygulamalarda projenin dosyalarına yazacaksınız: bir model dosyasına SELECT, bir YAML dosyasına test ya da ayar. Her uygulama aynı beş adımla yapılır:

1. Dosyayı soldaki gezginde açın.
2. Dosyadaki yorumun anlattığı görevi yapın; görevin birden çok adımı varsa adımlar numaralıdır (①, ②, ③). SQL dosyalarında yorum satırı `--` ile, YAML dosyalarında `#` ile başlar. Kalıplar bu dosyada, her uygulamanın altında.
3. Dosyayı Ctrl+S (Mac'te Cmd+S) ile kaydedin.
4. dbt terminalinde uygulamanın komutunu çalıştırın.
5. Çıktıyı okuyun ve kontrolü yapın.

Uygulamayı bitiremezseniz: çözüm slaytından sonra eğitmen çözümü sohbete yapıştırır. Dosyanıza koyup aynı komutu çalıştırın ve sonraki uygulamaya geçin.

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

**Uygulama 1: en yoğun saat (15 dakika)**

İstanbul Mobilite Veri Platformu'nun veri ekibindesiniz. Toplu ulaşım planlama ekibi ek seferleri hangi saatlere koyacağına karar verecek ve platformdan tek bir cevap bekliyor: günün en yoğun saati hangisi, o saatte kaç yolculuk yapılıyor? Cevabı yeni bir gold modeli verecek. Verinin hangi modelde durduğunu siz bulacaksınız.

- Dosya: `dbt/models/gold/saatlik_yolculuk.sql`. Dosyada henüz SQL yok; başındaki yorum isteği ve modelin iki kolonunu anlatır: `saat` ve `yolculuk`.
- Önce saat bilgisinin hangi modelde durduğunu bulun. Modellerin dosyaları `dbt/models` klasöründe; bir modelin kolonlarını dosyasındaki SELECT gösterir.
- Bulduğunuz modeli `ref` ile okuyun ve yolculukları saate göre toplayın. Tek `ref`'li bir modelin kalıbı:

```
select <kolon> as <yeni_ad>,
       sum(<kolon>) as <yeni_ad>
from {{ ref('<model_adı>') }}
group by <kolon>
```

- Model yalnızca SELECT'tir: `CREATE TABLE` ve sondaki noktalı virgül yazılmaz.
- Dosyayı kaydedin. Çalıştırma, dbt terminalinde:

```
dbt-core run --select toplu_ulasim+
```

- Model adının sonundaki `+`: bu model ve ondan sonra gelen bütün modeller. Komut silver modelini ve ona bağlı modelleri sırayla kurar, toplam beş model; sizinki de aralarında.
- Kontrol, DuckDB terminalinde:

```
.read oturumlar/05/u5_1_kontrol.sql
```

- İlk sorgu saat sayısını ve iki toplamı yazar: 24 saat olmalı ve modelinizin toplamı fact tablosununkine eşit çıkmalı. İkinci sorgu en yoğun üç saati yazar.
- Sohbete: en yoğun saat ve o saatteki yolculuk sayısı.
- İleri görev: Hafta sonu da en yoğun saat aynı mı? Hafta sonu bilgisini taşıyan modeli bulun, modelinize `JOIN` ile ekleyin ve yolculukları saate ve hafta sonuna göre toplayın. Çalıştırma: `dbt-core run --select saatlik_yolculuk`. Sonuç DuckDB'de: `SELECT * FROM lake.gold.saatlik_yolculuk ORDER BY yolculuk DESC LIMIT 6;`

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

**Uygulama 2: gece işi uzuyor (15 dakika)**

Platformun gece işi trafik tablosunu her gece baştan kuruyor; yanıt dosyaları çoğaldıkça iş uzuyor. Platform ekibi modelin her gece yalnızca yeni gelen çekimleri işlemesini istiyor. Rapor ekibinin bir şartı var: API geç gelen ölçümleri ertesi gece yeniden gönderiyor ve aynı ölçüm iki kez sayılmamalı. Modeli artımlı yapacaksınız; kararlar sizin.

- Dosya: `dbt/models/silver/trafik_api.sql`
- Üç karar verin:
  - Yeniden gelen bir ölçüm tabloya yeni satır olarak mı eklenmeli, yoksa var olan satırı mı güncellemeli? Buna göre strateji seçilir; stratejiler slayttaki tabloda.
  - Bir ölçümü hangi iki kolon birlikte tanımlar? Bu iki kolon modelin anahtarıdır.
  - Her gece hangi kayıtlar okunmalı? Filtre hangi zamana bakmalı: ölçümün zamanına (`DATE_TIME`) mı, kaydın geldiği çekimin zamanına (`_cekim_zamani`) mı?
- ① `config`'in içine, `partitioned_by` satırının hemen üstüne. Boşluklar kararlarınız:

```
    materialized='___',
    unique_key=['___', '___'],
    incremental_strategy='___',
```

- ② `WHERE` satırının hemen altına:

```
{% if is_incremental() %}
  and ___ > (select max(___) from {{ this }})
{% endif %}
```

- Dosyayı kaydedin. Üç geceyi dbt terminalinde sırayla çalıştırın:

```
dbt-core run --select trafik_api --full-refresh --vars '{gece: "2024-02-02T01-10"}'
dbt-core run --select trafik_api --vars '{gece: "2024-02-03T01-10"}'
dbt-core run --select trafik_api --vars '{gece: "2024-02-04T01-10"}'
```

- Kontrol, her geceden sonra DuckDB terminalinde:

```
.read oturumlar/05/u5_2_kontrol.sql
```

- İkinci geceden sonra kontrolün son sorgusuna bakın. `sxk3xe` sensörünün 1 Şubat 21.00 ölçümü ilk çekimde 605 araçla geldi, ikinci çekimde 757 olarak düzeltildi. Doğru model bu ölçümü tek satırda, 757 olarak tutar. Sonuç farklıysa kararlarınızı gözden geçirin ve birinci geceden başlayarak yeniden çalıştırın.
- Üçüncü geceyi bir kez daha çalıştırın: satır sayısı değişmemeli.
- Sohbete: ikinci geceden sonra o ölçümün satır ve araç sayısı; üçüncü geceden sonra tablonun satır sayısı.
- Takılırsanız: `append` gelen her kaydı yeni satır olarak ekler, `merge` anahtarı tutan satırı günceller. Geç gelen bir ölçümün ölçüm zamanı eski, çekim zamanı yenidir.
- İleri görev: `dbt-core run --select trafik_api --full-refresh` ile modeli baştan kurun ve satır sayısını üç gecenin sonucuyla karşılaştırın.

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

**Uygulama 3: rapor ekibinin iki şikayeti (15 dakika)**

Rapor ekibi iki kusurun bir daha rapora ulaşmasını istemiyor: aynı trafik ölçümünün iki kez sayılması ve fact tablosunda hat boyutunda olmayan bir hat. Raporlama aracının da bir şartı var: fact tablosunun kolonları ve tipleri sözleşmedeki gibi kalmalı. Üç durumda da pipeline durmalı. Hangi testin hangi kusuru yakaladığına siz karar vereceksiniz.

- Dosyalar: `dbt/models/gold/gold.yml` ve `dbt/models/silver/trafik_api.yml`. Testlerin yeri yorumlarla işaretli.
- Test türleri:

| Test | Neyi yakalar |
|---|---|
| `not_null` | Boş değer |
| `unique` | Aynı değerin iki kez geçmesi |
| `accepted_values` | Listede olmayan değer |
| `relationships` | Başka bir modelde karşılığı olmayan değer |

- Kolon düzeyindeki bir testin yazılışı `gold.yml` dosyasında, fact tablosunun `gun` kolonunda. Model düzeyindeki bir test kolonların üstüne yazılır; iki kolonun birlikte tekil olması böyle sınanır:

```
    data_tests:
      - <test_türü>:
          arguments:
            column_name: "<KOLON1> || '-' || <KOLON2>"
```

- ① İki şikayet için birer test yazın.
- ② Sözleşmeyi açın: `gold.yml` dosyasında fact tablosunun altındaki iki satırı (`# config:` ve `#   contract: ...`) seçip Ctrl+/ (Mac'te Cmd+/) ile yorumdan çıkarın.
- Dosyaları kaydedin. Çalıştırma, dbt terminalinde:

```
dbt-core build --select fact_hat_gunluk trafik_api
```

- Build durursa hata tablosunu okuyun: hangi kolon, hangi tip, neden. Modeli düzeltin ve build'i yeniden çalıştırın.
- ③ Testiniz gerçekten yakalıyor mu? Kusuru kendiniz yaratın. DuckDB terminalinde fact tablosuna hat boyutunda olmayan bir hat ekleyin:

```
INSERT INTO lake.gold.fact_hat_gunluk VALUES (DATE '2024-01-15', 'HAYALET', 1, 1);
```

- dbt terminalinde testi çalıştırın, sonra tabloyu dbt ile yeniden kurup testi bir kez daha çalıştırın:

```
dbt-core test --select fact_hat_gunluk
dbt-core run --select fact_hat_gunluk
dbt-core test --select fact_hat_gunluk
```

- Sohbete: son build'in PASS, WARN ve ERROR sayıları; yarattığınız kusuru hangi testin yakaladığı.
- Takılırsanız: hat boyutunda olmayan bir hat, başka bir modelde karşılığı olmayan değerdir. Bir ölçümü iki kolon birlikte tanımlar; bu iki kolonu Uygulama 2'de anahtar yaptınız.
- İleri görev: fact modelinde bir kolonun adını değiştirip build'i çalıştırın, sözleşmenin hatasını okuyun ve adı geri alın.

## Blok 4 | Veri Sözleşmesi, Tazelik, Hacim Ve Lineage

Amaç: tabloyu kullanan ekiple yapılan anlaşmanın maddelerini ölçmek ve bir sayının kaynağını izlemek.

- Veri sözleşmesi, tabloyu üreten ekip ile kullanan ekip arasındaki yazılı anlaşmadır: `oturumlar/05/veri_sozlesmesi.yml`. Her maddesi ya bir dbt kontrolüyle ölçülür ya da bir süreci tarif eder.
- Tazelik bir kaynağa en son ne zaman veri geldiğini, hacim ne kadar veri geldiğini ölçer.
- Lineage verinin soy ağacıdır: her tablonun ve her kolonun nereden geldiği. OpenLineage bu bilgiyi her araç için aynı biçimde yazan açık standarttır: her iş başladığında ve bittiğinde bir olay yazar; olay işi, çalıştırmayı ve okunan, yazılan tabloları taşır.

**Uygulama 4: pazartesi sabahı denetim (20 dakika)**

Pazartesi sabahı rapor ekibi üç soruyla geliyor. Trafik verisi sözleşmedeki süre içinde mi geliyor? Birinci gecenin trafik verisi eksiksiz mi? Denetçi de soruyor: aylık raporda Ocak'ta 34 hattı için yazan 20.609.720 hangi dosyalardan geliyor? Ekip bir de şunu bilmek istiyor: silver'daki yolculuk kuralı değişirse hangi modeller etkilenir?

- ① Tazelik: veri zamanında geliyor mu? `dbt/models/kaynaklar.yml`, `trafik_dosyalari` kaynağının altındaki yorumun altına. `...` yerlerine sözleşmenin `tazelik` bölümündeki gün sayıları gelir (`veri_sozlesmesi.yml`). Kalıp:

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

- ② Hacim: gelmesi gereken verinin tamamı geldi mi? Tabloyu birinci geceye döndürüp hacim testini çalıştırın, sonra kalan iki geceyi alıp testi yeniden çalıştırın. dbt terminalinde, sırayla:

```
dbt-core run --select trafik_api --full-refresh --vars '{gece: "2024-02-02T01-10"}'
dbt-core test --select trafik_saatlik_hacim
dbt-core run --select trafik_api
dbt-core test --select trafik_saatlik_hacim
```

  Bandın dışında kalan saatleri DuckDB terminalinde `u5_4_kontrol.sql` gösterir. Bu saatler neden eksik? Tazelikle karşılaştırın: veri zamanında gelmiş olabilir ama eksik olabilir.

- ③ Kolonun kaynağı ve etkisi. Bütün projeyi kurup test edin, ardından olayları üretin. dbt terminalinde:

```
dbt-core build
/opt/lab/airflow/bin/python ../lab/lineage.py
```

  Dosya gezgininde `oturumlar/05/u5_4_kolon_kokeni.sql` dosyasını açın. Üst kısmı hazır; en alttaki üç sorguyu siz tamamlayacaksınız. `geriye` bir kolonu kaynağına kadar izler, `ileriye` bir kolon değişirse etkilenenleri bulur. DuckDB terminalinde:

```
.read oturumlar/05/u5_4_kolon_kokeni.sql
```

  Sorgu 1: rapordaki sayının başlangıç noktası, yani tablo ve kolon. Sorgu 2: zincirdeki silver adımı değişirse etkilenen kolonlar. Sorgu 3: zincirin sonundaki bronze tablosunun dosyaları. Her sorgudan sonra dosyayı kaydedip `.read`'i yeniden çalıştırın.

- Sohbete: tazeliğin sonucu, birinci gecede eksik çıkan saatler, iki dosyanın adı ve silver kuralı değişirse etkilenen modeller.
- Takılırsanız: rapordaki sayı `lake.gold.hat_aylik` görünümünün `yolculuk` kolonunda durur. Zincirin silver adımı Sorgu 1'in sonucunda görünür.
- İleri görev: 20.609.720'yi ham dosyadan yeniden hesaplayın. DuckDB'de Ocak dosyasının (`veri/toplu_ulasim_2024_01.csv.gz`) 34 hattı için `number_of_passage` toplamını alın. Sayı tutmayacak. Farkın nedenini zincirde ve silver modelinde bulun.

## Sık Görülen Hatalar

| Görülen hata | Nedeni | Ne yapılır |
|---|---|---|
| `No dbt_project.yml found at expected path` | Komut `dbt` klasörünün dışında | Önce `cd dbt` |
| `Could not find profile named 'lab'` | Hazırlığın bağlantı dosyası yok | Depo kökünde `bash oturumlar/05/hazirlik.sh` |
| `make: *** No rule to make target` | `make` komutu `dbt` klasöründe yazıldı | Önce `cd ..` |
| `Parser Error: syntax error at or near ")"` | Model dosyası boş ya da kaydedilmedi | SELECT yazılır, Ctrl+S |
| `Parser Error: syntax error at or near ";"` | Modelin sonunda noktalı virgül var | Noktalı virgül silinir |
| `Parser Error: syntax error at or near "{"` | `ref` tek süslü parantezle yazıldı | `{{ ref('toplu_ulasim') }}` |
| `Binder Error: Referenced column "transition_hour" not found in FROM clause!` | Okunan modelde saat kolonu yok; mesajın altındaki `Candidate bindings` o modelin bir kolonunu önerir | Saat bilgisini taşıyan model bulunur |
| `Binder Error: column "transition_hour" must appear in the GROUP BY clause` | `GROUP BY` satırı yok ya da saat orada değil | Saat kolonu `GROUP BY`'a yazılır |
| `Catalog Error: Table with name toplu_ulasim does not exist!` | Model adı `ref` olmadan yazıldı | `{{ ref('toplu_ulasim') }}` |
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
