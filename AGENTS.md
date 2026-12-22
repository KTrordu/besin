## graphify

This project has a knowledge graph at graphify-out/ with god nodes, community structure, and cross-file relationships.

Rules:
- For codebase questions, first run `graphify query "<question>"` when graphify-out/graph.json exists. Use `graphify path "<A>" "<B>"` for relationships and `graphify explain "<concept>"` for focused concepts. These return a scoped subgraph, usually much smaller than GRAPH_REPORT.md or raw grep output.
- If graphify-out/wiki/index.md exists, use it for broad navigation instead of raw source browsing.
- Read graphify-out/GRAPH_REPORT.md only for broad architecture review or when query/path/explain do not surface enough context.
- After modifying code, run `graphify update .` to keep the graph current (AST-only, no API cost).

## Proje dokümanları

Önce `docs/` klasörünü oku:

- `docs/HARITA.md`: mimari, "ne nerede" tablosu, veri modeli kuralları, komutlar
- `docs/SORUNLAR.md`: numaralı hata listesi (B-01, B-02, ...) ve durumları
- `docs/YOL_HARITASI.md`: çalışma sırası, özellik fikirleri, karar bekleyenler
- `docs/GUNLUK.md`: oturum kayıtları ve kararlar
- `docs/PROMPTLAR.md`: hazır iş promptları (P0, P1, ...) ve ortak kurallar

Kurallar:
- İş bitince ilgili B maddesinin durumunu güncelle ve `docs/GUNLUK.md` dosyasına kısa kayıt ekle.
- Mimari, veri modeli ya da dosya yapısı değişirse `docs/HARITA.md` dosyasını da güncelle.
- `WorkoutType` ve `MealType` diske sıra numarasıyla yazılır: yeni değer yalnızca sona eklenir.
- `Meal` değerleri toplamdır; `MealItem`, `RecipeIngredient` ve `SavedFood` değerleri 1 porsiyon içindir.
- Hata düzeltirken önce hatayı gösteren testi yaz.
- Uygulama gerçek bir Android telefonda gerçek veriyle kullanılıyor: telefonda `flutter run` / `flutter install` çalıştırma, uygulamayı kaldırma. Ayrıntı: `docs/PROMPTLAR.md`.
