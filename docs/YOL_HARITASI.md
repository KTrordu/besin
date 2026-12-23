# Yol Haritası

Son güncelleme: 2026-12-23. B numaraları [SORUNLAR.md](SORUNLAR.md) içindedir.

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
- [ ] iOS derleme akışı: AI adresi ve sabit Flutter sürümü (B-12). iOS kullanılacağı zaman

## Sonrası

### Özellikler
Aşağıdaki listeden seçilecek.

### Veritabanı
- [ ] SQLite'a geçiş (B-11)

## Özellik fikirleri

Hepsi öneri, karar verilmedi.

| Fikir | Neden | Büyüklük |
|---|---|---|
| Gram ile giriş | Barkod 100 g veriyor, her seferinde bölme yapmak gerekiyor | Orta |
| Son ve sık yenenler | Her gün benzer şeyler yenince iki dokunuşla ekleme | Küçük |
| Kayıtlı besinlerde arama | Şu an önce kategori, sonra besin seçiliyor | Küçük |
| Dünkü öğünü kopyala, öğünü başka güne taşı | Tekrarlayan öğünler | Küçük |
| Öğün türünü saate göre seç | Şu an hep "Kahvaltı" ile başlıyor | Küçük |
| Otomatik yedek ya da yedek hatırlatması | Telefon ya da uygulama giderse veri kaybı | Orta |
| Ayarlanabilir su hedefi ve bardak boyu | Şu an sabit 2000 / 250 ml | Küçük |
| Kiloda hareketli ortalama | Geçmiş ekranı hazır (B-15) | Küçük |
| Antrenman etiketi ile set kayıtlarını bağla | Aynı bilgi iki kez giriliyor | Orta |
| Haftalık özet | Hedefe uyum ve eğilim | Orta |
| Ana ekran widget'ı | Uygulamayı açmadan kalan kalori ve su | Büyük |

## Karar bekleyenler

1. Hedefi aşmak seriyi etkilemeli mi? Şu an yalnızca alt sınır var.
2. Uygulama kişisel mi kalacak, mağazaya çıkacak mı? AI güvenliği ve veritabanı önceliği buna bağlı.
