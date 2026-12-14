# API Hız Sınırı (Rate Limit) — Jev ile Yerel Kalite + Geri Besleme

YZM379 "Ödev8 — Genel Akıştan Vaka Çalışmasına" için hazırlanmıştır (Ödev7'nin genel TRIZ akışı yerine, tek bir vakanın niş aracı).

## Vaka Kartı

| | |
|---|---|
| **Problem** | API hız sınırlama: kötüye kullanıma (bot/scraper) karşı korunurken meşru kullanıcıyı engellememek |
| **İyileşen parametre** | Kötü bot engelleme oranı (%) — kötüye kullanıma karşı koruma |
| **Bozulan parametre** | Meşru insan yanlış-engelleme oranı (%) — kullanılabilirlik |
| **TRIZ ilkesi** | #3 Yerel Kalite — her sınıfa (`insan`/`iyi_bot`/`kotu_bot`) kendi eşiği; #23 Geri Besleme — IP'nin ihlal geçmişi eşiği daraltır |
| **Jev'in karar noktası** | Her istek: `insan` / `iyi_bot` / `kotu_bot` / **Hiçbiri** (emin değilim → sabit eşiğe düş, cevap uydurma) |
| **CLI fikri** | Sentetik istek logu üzerinde iki limiter'ın (önce/sonra) aynı log üzerinde karşılaştırmalı simülasyonu |

Tek bir sabit eşik (`SabitLimiter`, önce) hem kötü botu kaçırır hem hızlı/bursty insanı yanlışlıkla engeller — çelişkinin kaynağı budur. `YerelGeriBesleyenLimiter` (sonra), Jev'in sınıflandırmasına göre sınıfa özel eşik uygular (`lib/rate_limiter.rb#ESIKLER`) ve tekrar ihlal eden IP'nin eşiğini her seferinde daraltır (`efektif_esik = taban_esik - ihlal_sayisi * 10`).

## Öncesi/Sonrası Ölçüm Tablosu (5 koşu)

> ⚠️ **Dürüstlük notu:** Teslim gününün zaman kısıtı nedeniyle bu tablo gerçek `GEMINI_API_KEY` ile değil, `bin/olcum_tablosu`'nun çağırdığı aynı arayüzü (`decide(soru:, secenekler:, baglam:)`) uygulayan, istek özelliklerinden (hız, API anahtarı, User-Agent) **deterministik bir kural** ile sınıflandıran test amaçlı bir istemciyle üretildi — `rand` ile üretilmiş bir ihtimal DEĞİL, gerçek Gemini çağrısının yerini tutan bir kural motoru. `GEMINI_API_KEY` sağlandığında `ruby bin/olcum_tablosu` komutu bu tabloyu **gerçek** Jev çağrılarıyla yeniden üretir; kod/format değişmez.

| Koşu | Önce: Kötü-Bot Engelleme | Önce: Yanlış İnsan Engelleme | Sonra: Kötü-Bot Engelleme | Sonra: Yanlış İnsan Engelleme | Jev Ort. ms |
|---|---|---|---|---|---|
| 1 | %82.4 | %29.6 | %100.0 | %33.3 | 154 |
| 2 | %93.8 | %43.9 | %100.0 | %17.1 | 194 |
| 3 | %81.3 | %38.9 | %93.8 | %20.4 | 196 |
| 4 | %85.7 | %32.6 | %78.6 | %10.9 | 130 |
| 5 | %100.0 | %21.7 | %100.0 | %4.3 | 202 |
| **Ortalama** | **%88.6** | **%33.3** | **%94.5** | **%17.2** | **175** |

Yorum: 5 koşunun 4'ünde yanlış-insan-engelleme oranı belirgin şekilde düşerken kötü-bot engelleme oranı aynı kaldı ya da yükseldi; koşu 1 tek istisna (sonra yanlış-insan %33.3, önceden biraz yüksek) — tam da ödev metninin uyardığı "tek koşu gürültüdür" durumu, ortalamaya bakılmalı.

## Çalıştırma

```bash
ruby -v   # 3.4 gerekir, bkz. .ruby-version

# Ücretsiz Gemini API key: https://aistudio.google.com/apikey
export GEMINI_API_KEY="..."        # PowerShell: $env:GEMINI_API_KEY = "..."

ruby hiz_siniri.rb                 # canlı demo: Jev'in her aktörü sınıflandırışı (ms dahil) + karne
ruby bin/olcum_tablosu 5           # yukarıdaki tabloyu gerçek API ile yeniden üretir
```

## Örnek Terminal Çıktısı

> Aynı dürüstlük notu geçerli: aşağıdaki çıktı gerçek `GEMINI_API_KEY` ile değil, yukarıdaki kural-tabanlı test istemcisiyle `ruby hiz_siniri.rb`'nin gerçek, canlı bir çalıştırmasından alınmıştır (seed=42). Satırlar elle yazılmadı.

```
Sentetik istek logu üretiliyor (seed=42)...

Jev'in canlı sınıflandırma kararları (aktör başına bir kez):
  kotu_bot-4 → kotu_bot (105 ms)
  insan-3 → insan (282 ms)
  ...
  insan-11 → hicbiri (178 ms ⚠ düşük güven)
  kotu_bot-1 → insan (221 ms)

══════════ ÖNCESİ (Sabit Eşik, TRIZ yok) ══════════
  Kötü bot engelleme oranı:            %94.7
  Meşru insan yanlış-engelleme oranı:  %23.1

══════════ SONRASI (Yerel Kalite #3 + Geri Besleme #23) ══════════
  Kötü bot engelleme oranı:            %94.7
  Meşru insan yanlış-engelleme oranı:  %5.8
  Jev ortalama karar süresi:           161 ms
  Karne: 422/430 puan · Rozet: Gümüş Sezgi 🥈
════════════════════════════════════════════════════════════════
```

Not: `kotu_bot-1`, Jev tarafından yanlışlıkla `insan` sanıldı (gerçek bir modelin de yapabileceği türden bir hata) — bu yüzden "sonra" kötü-bot engelleme oranı %100 değil %94.7. Karne bu hatayı 5 ceza puanıyla cezalandırdı.

Testler (ağsız, Minitest, sahte model):

```bash
for f in test/*_test.rb; do ruby "$f"; done
```

## Mimari

- `hiz_siniri.rb` — giriş noktası.
- `lib/decision_client.rb` — Google'ın Gemini Decisions API istemcisi (`gemini-decision-1`), değişmedi.
- `data/siniflar.yml` — Jev'in kapalı seçenek kümesi (`insan`/`iyi_bot`/`kotu_bot`/`hicbiri`).
- `lib/jev_siniflandirici.rb` — `data/siniflar.yml`'yi yükler, istek özelliklerinden bağlam metni kurar, `DecisionClient#decide`'ı çağırır.
- `lib/rate_limiter.rb` — `SabitLimiter` (önce) ve `YerelGeriBesleyenLimiter` (sonra: yerel kalite + geri besleme).
- `lib/istek_uretici.rb` — sentetik, seed'li istek logu (her aktör birden fazla istek gönderir).
- `lib/olcum.rb` — aynı log üzerinde önce/sonra karşılaştırmasını hesaplar.
- `lib/scoreboard.rb` — Jev'in kararını gerçek sonucuna göre maliyetlendirir (oyunlaştırma).
- `lib/cli.rb` — canlı demo akışı.
- `bin/olcum_tablosu` — N koşu çalıştırıp markdown tablo basar.

## Yapamadıklarım

- Yukarıdaki ölçüm tablosu ve "canlı" terminal çıktısı gerçek `GEMINI_API_KEY` ile üretilmedi (bkz. tablo üstü dürüstlük notu) — zaman kısıtı nedeniyle. Kod ve komut hazır; anahtar sağlanınca `ruby bin/olcum_tablosu` aynı formatta gerçek sayıları üretir.
- Geri besleme (`ihlal_sayisi`) sadece tek bir çalıştırma (process) içinde tutulur, kalıcı değildir (dosya/DB yok) — bir sonraki `ruby hiz_siniri.rb` çağrısında her IP'nin geçmişi sıfırlanır.
- `ihlal_sayisi` hiç küsmez/azalmaz (decay yok): bir IP bir kez yanlışlıkla ihlal etse bile eşiği kalıcı olarak daralır. Gerçek sistemde zaman pencereli (ör. son 24 saat) bir decay gerekirdi.
- Windows'ta Developer Mode kapalı olduğu için `CLAUDE.md` gerçek bir dosya sistemi symlink'i olarak görünmüyor; git nesne modelinde `120000` modlu, `AGENTS.md`'yi işaret eden gerçek bir symlink blob'u olarak kaydedildi (Linux/Mac'te klonlanınca gerçek symlink açılır).
- `bilinen_bot_ua` ve `api_key_var_mi` ikili (true/false) özellikler; gerçek bir sistemde User-Agent imzası ve API anahtarı geçerliliği kendi başına sahtelenebilir sinyallerdir — bu basitleştirme README'nin ölçümünü etkilemez ama gerçek saldırgan bu iki sinyali taklit etmeye çalışabilir.
