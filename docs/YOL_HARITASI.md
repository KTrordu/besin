# Yol Haritası

Son güncelleme: 2026-12-24. B numaraları [SORUNLAR.md](SORUNLAR.md) içindedir.

## Sıra

Uygulama Android'de kullanılıyor; günlük kullanım hataları öne alındı. Hazır promptlar: [PROMPTLAR.md](PROMPTLAR.md).

- [x] P0: AI çalışmasını commit et (B-03)
- [x] P1: Sayı girişi ve miktar (B-04, B-06)
- [x] P2: Öğün düzenleme (B-07, B-08, B-09)
- [x] P3: Gün geçişi ve hedef (B-05, B-10)
- [x] P4: Yedek yükleme ve bozuk kayıt (B-01, B-02)
- [x] P5: Öğün grubu ve barkod (B-13, B-14, B-17, B-18)
- [x] P6: Kilo geçmişi ve Antrenman sekmesi (B-15, B-16)
- [x] P7: Küçük hatalar, temizlik, CI (B-19, B-20, B-12'nin test kısmı)
- [x] P8: Eklerken kalan haklar
- [x] P9: Taslakların saklanması
- [x] P10: Gramla giriş
- [ ] Hızlı ekleme: son ve sık yenenler, arama, saate göre öğün türü, dünkü öğünü kopyalama
- [ ] Otomatik yedek
- [ ] iOS derleme akışı: AI adresi ve sabit Flutter sürümü (B-12). iOS kullanılacağı zaman

## Sonrası

### Veritabanı
- [ ] SQLite'a geçiş (B-11)

## Özellik fikirleri

Hepsi öneri, karar verilmedi. Seçilenler yukarıdaki sıraya taşındı.

| Fikir | Neden | Büyüklük |
|---|---|---|
| Öğünü başka güne taşı | Yanlış güne girilen öğün | Küçük |
| Ayarlanabilir su hedefi ve bardak boyu | Şu an sabit 2000 / 250 ml | Küçük |
| Kiloda hareketli ortalama | Geçmiş ekranı hazır (B-15) | Küçük |
| Antrenman etiketi ile set kayıtlarını bağla | Aynı bilgi iki kez giriliyor | Orta |
| Haftalık özet | Hedefe uyum ve eğilim | Orta |
| Ana ekran widget'ı | Uygulamayı açmadan kalan kalori ve su | Büyük |

## Karar bekleyenler

1. Hedefi aşmak seriyi etkilemeli mi? Şu an yalnızca alt sınır var.
2. Uygulama kişisel mi kalacak, mağazaya çıkacak mı? AI güvenliği ve veritabanı önceliği buna bağlı.
