# Hat Kaydının Değişiklik Olayları

`hat_olaylari.json` dosyası, kaynak sistemdeki hat kaydının 1 Şubat 2024 değişikliklerini taşır: 30 olay. Kaynak sistem lab için kurgulandı; hat kodları ve güzergahlar toplu ulaşım veri setinin Ocak ve Şubat 2024 dosyalarından alındı. Dosya Debezium olay biçiminin sadeleştirilmiş halindedir: her satır bir JSON nesnesidir.

| Alan | Anlamı |
|---|---|
| `lsn` | Değişikliğin kaynak veritabanının işlem günlüğündeki sıra numarası. Büyük numara daha sonra olmuş değişikliktir |
| `op` | Olayın türü: `c` ekleme, `u` güncelleme, `d` silme |
| `before` | Değişiklikten önceki satır; eklemede boştur |
| `after` | Değişiklikten sonraki satır; silmede boştur. Ekleme olayları `acilis_tarihi` alanını da taşır |

| Olay | Sayı |
|---|---|
| Kalkan hat: Ocak'ta çalışıp Şubat'ta görünmeyen hat (`d`) | 12 |
| Yeni hat: Şubat'ta ilk kez görünen hat (`c`) | 13 |
| 500T'nin güzergah değişikliği (`u`) | 2 |
| Yanlışlıkla açılıp aynı sabah kapatılan 500TK hattı (`c` ve `d`) | 2 |
| İkinci kez gelen silme olayı | 1 |

Dosyanın satır sırası olayların oluş sırası değildir: 500T'nin iki güncellemesi dosyaya ters sırayla yazılmıştır. Olaylar `lsn` sırasıyla uygulanır. Dosyanın son satırı ilk silme olayının kopyasıdır: olay kaynağı bir olayı kaybetmemek için gerektiğinde yeniden gönderir.

Kaynak: İBB Açık Veri Portalı (data.ibb.gov.tr), İBB Açık Veri Lisansı. 500T'nin Şubat güzergahı, 500TK hattı ve tekrar eden olay eğitim için eklenmiştir.
