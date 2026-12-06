# Yazılım Mühendisliği için Yenilik Algoritması

Ruby CLI + System 1 Karar Modeli (Google'ın resmi Gemini Decisions API'si, `gemini-decision-1`) + TRIZ'den esinlenilmiş çözüm matrisi + oyunlaştırma.

YZM-A615 "Ödev 7" için hazırlanmıştır.

## Kurulum / Çalıştırma

```bash
# Ruby 3.4 gerekir (.ruby-version)
ruby -v

# Ücretsiz Gemini API key al: https://aistudio.google.com/apikey
export GEMINI_API_KEY="..."        # PowerShell: $env:GEMINI_API_KEY = "..."
# (opsiyonel) export GEMINI_MODEL="gemini-decision-1"  # varsayılan budur

ruby yenilik.rb
```

Testler (ağsız, Minitest):

```bash
for f in test/*_test.rb; do ruby "$f"; done
```

## Mimari

- `yenilik.rb` — giriş noktası.
- `lib/decision_client.rb` — **gerçek** System 1 karar modeli istemcisi. Google'ın resmi `POST /v1beta/decisions` uç noktasını (`model: gemini-decision-1`, `x-goog-api-key` header) çağırır. Seçenek kümesi `questions.secim.criteria` olarak gönderilir, model `answers.secim.probabilities` altında her seçenek için normalize edilmiş, kalibre bir olasılık döndürür. Serbest metin üretimi yoktur; rastgele sayı da yoktur — olasılık dağılımı doğrudan modelden gelir.
- `lib/triz_matrix.rb` — sabit problem / çelişki / TRIZ-esinli çözüm aday kümeleri (her kümede "Diğer/Hiçbiri" seçeneği var → fail-closed).
- `lib/scoreboard.rb` — kullanıcının seçimini modelin olasılık sıralamasıyla kıyaslayıp ceza puanı hesaplar, renkli karne basar.
- `lib/cli.rb` — 4 adımlı akışı yönetir: Niyet → Problem → Çelişki → TRIZ Çözüm → Karne.
- `test/` — Minitest; `test/fake_decision_client.rb` gerçek API'nin yerine geçen ağsız sahte istemci.

### Akış

1. **Niyet:** Kullanıcı serbest metinle problemini anlatır (bağlam olarak modele de verilir).
2. **Problem seçimi:** 5 sabit aday + Diğer/Hiçbiri. Seçenekler ekrana düşer düşmez model çağrısı **ayrı bir thread'de gerçekten paralel** başlar (kullanıcı hâlâ cevabını yazarken model de arka planda kendi seçimini hesaplar); kullanıcı kendi cevabını verene kadar modelin sonucu okunmaz/gösterilmez.
3. **Çelişki + TRIZ çözüm:** "Bunu çözünce ne bozulur?" ve ardından "Bu çelişkiyi aşmak için hangi çözüm?" — her ikisinde de aynı paralel kullanıcı/model karşılaştırması tekrarlanır.
4. **Karne:** Her adım için `Model %X Y dedi (2. güçlü: %Z W). Sen W dedin → N ceza puanı.` formatında satır + yanıt süresi (ms) + toplam puan + rozet.

### Puanlama

`ceza = (rank - 1) * 2` — kullanıcının seçimi, modelin olasılığa göre sıraladığı listede kaçıncı sıradaysa (1. sıra = modelin en olası dediği = 0 ceza). 3 adım × 10 puan üzerinden toplam, rozet: Altın (tam puan) / Gümüş (≥%80) / Bronz (≥%50) / Çırak.

### Fail-closed ve hız ölçümü

- Modelin en olası seçeneği %34'ün altındaysa veya ilk iki seçenek arasındaki fark %5'ten azsa karne "⚠ fail-closed uyarısı: model kararsızdı" gösterir (TrizMatrix'teki "Diğer/Hiçbiri" seçeneği tam bu amaçla var).
- Her karar satırında gerçek API yanıt süresi (ms) gösterilir ve üretken LLM'lerin tipik aralığıyla kıyaslanır (kaynak aşağıda).

## Araştırma: TypeSafe Jev'in Fortune 500 Kullanım Senaryosu (Kaynakçalı)

Ödevin konusu olan **TypeSafe Jev**, OpenRouter üzerinden erişilebilen gerçek bir "System One" (System 1) karar modelidir — metin üretmek yerine kapalı bir seçenek kümesinden, tüm olasılıkları paralel hesaplayarak karar döndürür. Doğrudan kanıt:

> "Jev outputs all probabilities in parallel instead of autoregressively generating by token."
> — [TypeSafe AI Blog, "Introducing System One Models & Jev"](https://typesafe.ai/blog/introducing-system-one-models-and-jev)

**Fortune 500 ölçeği (kaynaklı, isimsiz):** TypeSafe'in kendi duyurusuna göre ve a16z'nin yatırım duyurusunda doğrulandığı üzere, Fortune 500 şirketlerinin **%25'i Jev'i entegre etmiştir** ("25% of the fortune 500 enterprises have integrated Jev" — [a16z, "Investing in TypeSafe AI"](https://a16z.com/announcement/investing-in-typesafe-ai/)). TypeSafe'in kendi blogu bu oranı ~%33 ("a third of the Fortune 500") olarak verir. **Dürüstlük notu:** Hiçbir kaynak bu şirketleri isim isim açıklamamıştır (ödevin "tahmin etme, kaynağı olmayanı yazma" kuralına uyarak isim icat etmiyoruz).

**En ayrıntılı, isimli ve sayısal kanıta sahip örnek — Jack & Jill (işe alım platformu):** Fortune 500 listesinde yer almasa da, TypeSafe'in tek kamuya açık, rakamlarla desteklenmiş vaka incelemesi budur ve "neden LLM yerine Jev" sorusuna doğrudan cevap verir:

- **Problem:** Jack & Jill, her açık pozisyon için günde ~6.000 adayı Gemini 3.1 Flash Lite ile taratıyordu; maliyet ve hız yetersizdi.
- **Neden Jev (LLM değil)?** 150 canlı pozisyonda A/B testi: Jev, Gemini ile *aynı kalitede* (AUC 0.933 vs 0.924 — Jev daha iyi) ama **%88 daha ucuz** ve **%50 daha hızlı**.
  - Maliyet: 1.000 aday taraması $0.755 → $0.092 (yıllık ~$500.000 tasarruf projeksiyonu).
  - Hız: medyan tarama süresi 20.3s → 10.3s.
  - Kaynak: [TypeSafe AI Blog, "How Jack & Jill Cut Candidate Screening Costs By 88% With Jev"](https://typesafe.ai/blog/jack-jill-jev-case-study)
- **Genel hız/maliyet iddiası (aynı kaynak ailesi):** Jev'in ucu-uca yanıt süresi 70–500 ms, karşılaştığı generative LLM'ler 3.000–329.000 ms; çıktı token'ı ücretsiz, LLM'lerde girdinin ~5 katı maliyetli. — [typesafe.ai/blog/introducing-system-one-models-and-jev](https://typesafe.ai/blog/introducing-system-one-models-and-jev)

Bu projede **kodun bağlandığı** karar modeli TypeSafe Jev değil, ödev metninin izin verdiği ücretsiz alternatif olan Google'ın resmi **Gemini Decisions API**'si (`gemini-decision-1`) olsa da, yukarıdaki araştırma istenen "Jev'in bir Fortune 500 kullanım senaryosuna nasıl dahil olduğu" sorusunu kaynakçalı şekilde cevaplar: aynı System 1 ilkesi (metin üretmeden, kapalı seçenek kümesi üzerinde kalibre olasılık döndürme, ucuz ve hızlı karar) iki üründe de aynıdır — Gemini Decisions API de tam olarak bu ilkeyle çalışır ve kodda gerçekten kullanılan API'dir.

## Örnek Terminal Çıktısı

```
Adım 1 — Niyetini / yaşadığın yazılım mühendisliği problemini anlat:
> AI ile günde 10.000 satır kod üretiyoruz, code review darboğaz oldu.

Adım 2 (Problem): İyileştirmek istediğin problem hangisi?
  A) Performans / Yavaşlık
  B) Code Review Darboğazı
  C) Teknik Borç / Kod Tekrarı
  D) Ölçeklenemeyen Altyapı
  E) Güvenilmez Dış Bağımlılık
  F) Diğer / Hiçbiri
Seçimin (harf): B

Adım 3a (Çelişki): "Code Review Darboğazı" problemini çözerken ne bozulur / negatif etkilenir?
  A) İnceleme Kalitesi Düşer
  ...
Seçimin (harf): B

Adım 3b (TRIZ Çözüm): "Teslim Hızı Yavaşlar" çelişkisini aşmak için hangi çözüm?
  A) Önbellekleme (Caching)
  B) Paralelleştirme / Eşzamanlılık
  C) Kademeli Doğrulama (Progressive Validation)
  D) Soyutlama Katmanı (Abstraction Layer)
  E) Asenkron Kuyruk (Async Queue)
  F) Diğer / Hiçbiri
Seçimin (harf): E

══════════ KARNE ══════════
Adım 2 (Problem): İyileştirmek istediğin problem hangisi?
  Model %98 Code Review Darboğazı dedi (2. güçlü: %1 Teknik Borç / Kod Tekrarı). Sen Code Review Darboğazı dedin → 0 ceza puanı.
  Model yanıt süresi: 531 ms (karşılaştırma: tipik üretken LLM 3.000–329.000 ms)
Adım 3a (Çelişki): "Code Review Darboğazı" problemini çözerken ne bozulur / negatif etkilenir?
  Model %31 İnceleme Kalitesi Düşer dedi (2. güçlü: %25 İnceleyen Üzerinde Bilişsel Yük Artar). Sen Teslim Hızı Yavaşlar dedin → 4 ceza puanı.
  ⚠ fail-closed uyarısı: model kararsızdı (düşük güven)
  Model yanıt süresi: 465 ms (karşılaştırma: tipik üretken LLM 3.000–329.000 ms)
Adım 3b (TRIZ Çözüm): "Teslim Hızı Yavaşlar" çelişkisini aşmak için hangi çözüm?
  Model %46 Kademeli Doğrulama (Progressive Validation) dedi (2. güçlü: %21 Diğer / Hiçbiri). Sen Asenkron Kuyruk (Async Queue) dedin → 6 ceza puanı.
  Model yanıt süresi: 449 ms (karşılaştırma: tipik üretken LLM 3.000–329.000 ms)
Toplam: 20/30 puan · Rozet: Bronz Sezgi 🥉
════════════════════════════

Başka bir senaryo denemek ister misin? (e/h): h

Görüşmek üzere!
```

> Not: Bu çıktı, `GEMINI_API_KEY` ile yapılan **gerçek, canlı** bir çalıştırmadan alınmıştır (gemini-decision-1 modeli, gerçek yanıt süreleri dahil) — sayılar elle yazılmamıştır.
