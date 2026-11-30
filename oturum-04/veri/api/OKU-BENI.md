# Kayıtlı API Yanıtları

Bu klasördeki JSON dosyaları, Saatlik Trafik Yoğunluk Veri Seti'nin 1 ve 2 Şubat 2024 kayıtlarını taşır. Dosyalar lab için `veri/trafik_2024_02.csv.gz` dosyasından üretildi. Biçimleri, İBB Açık Veri Portalı'nın kullandığı CKAN yazılımının `datastore_search` yanıt biçimidir: kayıtlar `result.records` dizisinde durur, `_id` dışındaki değerler metin olarak gelir, bir sayfada en çok 32.000 kayıt bulunur. `resource_id` alanındaki `lab-trafik-2024-02` değeri dosyaların lab üretimi olduğunu gösterir.

Her ölçüm günü bir klasördür. Günün ilk çekimi ertesi gece 01:10'da yapılır. İlk çekimde son üç saatin (21:00-23:00) bazı ölçümleri henüz yoktur, bazılarının araç sayısı eksiktir. Bir sonraki gece 01:10'daki çekim bu üç saati kaynağın tamamladığı haliyle yeniden verir.

| Dosya | Çekim zamanı | Kayıt | İçerik |
|---|---|---|---|
| `trafik_1_subat/2024-02-02T01-10_sayfa1.json` | 2 Şubat 2024 01:10 | 32.000 | 1 Şubat'ın ilk çekimi, 1. sayfa |
| `trafik_1_subat/2024-02-02T01-10_sayfa2.json` | 2 Şubat 2024 01:10 | 24.426 | 1 Şubat'ın ilk çekimi, 2. sayfa |
| `trafik_1_subat/2024-02-03T01-10_sayfa1.json` | 3 Şubat 2024 01:10 | 7.185 | 1 Şubat'ın 21:00, 22:00 ve 23:00 saatleri, ikinci çekim |
| `trafik_2_subat/2024-02-03T01-10_sayfa1.json` | 3 Şubat 2024 01:10 | 32.000 | 2 Şubat'ın ilk çekimi, 1. sayfa |
| `trafik_2_subat/2024-02-03T01-10_sayfa2.json` | 3 Şubat 2024 01:10 | 24.589 | 2 Şubat'ın ilk çekimi, 2. sayfa |
| `trafik_2_subat/2024-02-04T01-10_sayfa1.json` | 4 Şubat 2024 01:10 | 7.200 | 2 Şubat'ın 21:00, 22:00 ve 23:00 saatleri, ikinci çekim |

Dosya adının ilk 16 karakteri yanıtın çekildiği zamanı verir. Aynı gecenin iki çekimi aynı dosya adını taşıyabilir: `2024-02-03T01-10_sayfa1.json` iki klasörde de vardır. Hangi günün kaydı olduğunu klasör söyler.

2 Şubat'ın ilk çekiminde kaynak, iki sayfanın istekleri arasında değişti. İkinci sayfa birinci sayfanın son 40 kaydıyla başlar; bu 40 kayıt iki sayfada da aynı değerlerle durur.

`_id` değeri çekimden çekime değişir: ikinci çekimde kayıtlar baştan numaralanır. Bir ölçümü `DATE_TIME` ve `GEOHASH` birlikte tanımlar.

Kaynak: İBB Açık Veri Portalı (data.ibb.gov.tr), İBB Açık Veri Lisansı. Geç tamamlanan saatler ve sayfa kayması lab kopyasında eğitim için canlandırılmıştır.
