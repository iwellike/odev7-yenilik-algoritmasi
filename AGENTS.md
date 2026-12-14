# AGENTS.md — Anayasa

Bu kurallar genel Ruby bilgisinin yetmediği, projeye özel ve tartışmasız maddelerdir. Genel bilgiyi tekrar yazma.

1. **Sürüm:** Ruby 3.4 (`.ruby-version`). Harici gem yok, sadece stdlib (`net/http`, `uri`, `json`, `minitest`).
2. **Vaka tek, sabit:** Bu proje genel bir "TRIZ sihirbazı" DEĞİLDİR — tek vaka API hız sınırıdır (rate limit). Kullanıcıya problem/çelişki/çözüm SEÇTİREN bir menü eklenmez; çelişki `lib/olcum.rb` içinde ölçülür (`%` oran + `ms`), çözüm `lib/rate_limiter.rb`'de zaten uygulanmıştır.
3. **Karar modeli gerçek olmalı:** `JevSiniflandirici.siniflandir`, `DecisionClient#decide` üzerinden Google'ın resmi `POST /v1beta/decisions` uç noktasını (`gemini-decision-1`) çağırır; seçenekler `criteria` olarak gönderilir, model GERÇEK kalibre bir olasılık dağılımı döndürür. `rand` veya serbest metin üreten bir "chatbot" ile değiştirmek YASAK.
4. **API anahtarı:** `ENV.fetch("GEMINI_API_KEY")`. Koda, teste veya git geçmişine asla gömülmez.
5. **Jev'in karar noktası (kesin):** Her istek kendi IP'si için EN FAZLA BİR KEZ sınıflandırılır (`YerelGeriBesleyenLimiter#siniflandirma_icin`, `@siniflar` önbelleği) — aynı aktörün tekrar istekleri modele tekrar sorulmaz. Seçenekler `data/siniflar.yml`'de durur (`JevSiniflandirici::SECENEKLER` bu dosyayı yükler, kodda tekrar yazılmaz), `insan` / `iyi_bot` / `kotu_bot` / `hicbiri`dir; `hicbiri` dosyadan SİLİNEMEZ: fail-closed şartı buna dayanır.
6. **Yerel Kalite (TRIZ #3) — kesin eşikler:** `YerelGeriBesleyenLimiter::ESIKLER = { insan: 50, iyi_bot: 160, kotu_bot: 15 }`. `hicbiri` bu Hash'te YOKTUR; `ESIKLER.fetch(sinif, SabitLimiter::SABIT_ESIK)` ile kasıtlı olarak sabit (TRIZ'siz) eşiğe düşer — "model Hiçbiri derse cevap uydurmaz" şartı bu satırdadır, silinemez.
7. **Geri Besleme (TRIZ #23) — kesin formül:** `efektif_esik = [taban_esik - ihlal_sayisi * 10, 5].max`. Bir IP her engellendiğinde kendi `ihlal_sayisi` artar; bir sonraki isteğinde eşiği daha dar olur. Bu formülü değiştirmeden önce `test/rate_limiter_test.rb#test_geri_besleme_...` testini tekrar oku.
8. **Veri modeli:** `IstekUretici::Istek` alanları `ip`, `istek_sayisi_son_dk`, `api_key_var_mi`, `bilinen_bot_ua`, `gercek_tur`. `gercek_tur` SADECE ölçüm/karne içindir — Jev'e asla bağlam olarak geçirilmez (`JevSiniflandirici.siniflandir` içindeki `baglam` string'ine bakıp doğrula).
9. **Puanlama (kesin):** `Scoreboard#ceza_hesapla` — `gercek_tur == :insan && engellendi_mi` → 5 (bozulan parametre gerçekleşti), `gercek_tur == :kotu_bot && !engellendi_mi` → 5 (iyileşen parametre başarısız), `gercek_tur == :iyi_bot && engellendi_mi` → 2, `sinif == :hicbiri` → 1, aksi halde 0. Sıra önemli (ilk eşleşen kural kazanır).
10. **Test:** `test/` ağsız çalışır; gerçek `DecisionClient` yerine `test/fake_decision_client.rb` enjekte edilir. Yeni test ağ çağrısı yapmamalı.
11. **Test komutu:** `for f in test/*_test.rb; do ruby "$f"; done`.
12. **Çalıştırma:** `GEMINI_API_KEY=... ruby hiz_siniri.rb` (canlı demo), `GEMINI_API_KEY=... ruby bin/olcum_tablosu [kosu_sayisi]` (ölçüm tablosu, varsayılan 5 koşu).
13. **Monkey patch / method_missing:** YASAK.
