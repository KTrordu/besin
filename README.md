# Besin :3

Flutter ile yazılmış kalori, makro, su, kilo ve antrenman takip uygulaması. Hesap ya da sunucu yok; bütün veriler telefonda durur. Android'de kullanılıyor.

## Özellikler

- Tek besin, çok besinli öğün ve tarif kaydı; günlük kalori ve makro hedefleri, seri
- Barkod okuma (Open Food Facts) ve isteğe bağlı "AI ile doldur" kartı
- Kategorili besin kütüphanesi, özel besin öğeleri (lif, sodyum gibi)
- Kilo geçmişi, su takibi, egzersiz ve set kayıtları, grafikler
- JSON yedekleme ve geri yükleme, otomatik güvenlik kopyaları, CSV dışa aktarma
- Türkçe, İngilizce, Almanca, Fransızca, İspanyolca ve Portekizce

## Geliştirme

CI ile aynı sürüm: Flutter 3.41.9.

```sh
flutter pub get
flutter analyze
flutter test
flutter run        # emülatörde
```

> Gerçek veri bulunan bir telefonda `flutter run` ve `flutter install` kullanmayın: bazı durumlarda uygulamayı kaldırıp verisini silebilirler. Ayrıntı: [docs/PROMPTLAR.md](docs/PROMPTLAR.md).

AI kartı yalnızca `AI_PROXY_URL` ve `AI_APP_KEY` değerleriyle derlenince görünür. Kurulumu: [ai_proxy/README.md](ai_proxy/README.md).

```sh
flutter build apk --release --dart-define=AI_PROXY_URL=... --dart-define=AI_APP_KEY=...
```

Release imzası için `android/key.properties` gerekir; bu dosya repoda yoktur.

## Belgeler

| Dosya | İçerik |
|---|---|
| [docs/HARITA.md](docs/HARITA.md) | Mimari, "ne nerede" tablosu, veri modeli kuralları |
| [docs/SORUNLAR.md](docs/SORUNLAR.md) | Numaralı hata listesi |
| [docs/YOL_HARITASI.md](docs/YOL_HARITASI.md) | Çalışma sırası ve fikirler |
| [docs/GUNLUK.md](docs/GUNLUK.md) | Oturum kayıtları ve kararlar |
