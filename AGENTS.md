# AGENTS.md — Anayasa

Bu kurallar genel Ruby bilgisinin yetmediği, projeye özel ve tartışmasız maddelerdir. Genel bilgiyi tekrar yazma.

1. **Sürüm:** Ruby 3.4 (`.ruby-version`). Harici gem yok, sadece stdlib (`net/http`, `uri`, `json`, `minitest`).
2. **Karar modeli gerçek olmalı:** `DecisionClient#decide`, Google'ın resmi `POST /v1beta/decisions` uç noktasını (`gemini-decision-1`) çağırır; seçenekler `criteria` olarak gönderilir, model `answers.secim.probabilities` ile GERÇEK, kalibre bir olasılık dağılımı döndürür (serbest metin üretmez). `rand` veya serbest metin üreten bir "chatbot" ile değiştirmek YASAK — ödev 0 puan şartı budur.
3. **API anahtarı:** `ENV.fetch("GEMINI_API_KEY")`. Koda, teste veya git geçmişine asla gömülmez.
4. **Kullanıcı modeli görmeden seçer:** Akışta her adımda önce kullanıcı seçimi okunur (`sor_secim`), model çağrısı ONDAN SONRA yapılır (`lib/cli.rb#adim_sec`). Bu sırayı değiştirme — aksi halde kullanıcı modelin cevabını görüp etkilenir.
5. **Puanlama (kesin):** `Scoreboard#kaydet`, kullanıcının seçimini modelin olasılığa göre sıraladığı listede bulur; `ceza = (rank - 1) * 2` (rank 1 = model birincisi = 0 ceza). Bu formülü ödev metnindeki örnek (2. güçlü seçenek → 2 ceza) doğrular, değiştirmeden önce o örneği tekrar kontrol et.
6. **Veri modeli:** `TrizMatrix::PROBLEMS` / `CONTRADICTIONS` / `SOLUTIONS` sabit seçenek kümeleridir, her biri `OTHER_ID = "F"` (Diğer/Hiçbiri) içerir — fail-closed davranış bu alana dayanır, silinemez.
7. **Test:** `test/` ağsız çalışır; gerçek `DecisionClient` yerine `test/fake_decision_client.rb` enjekte edilir. Yeni test ağ çağrısı yapmamalı.
8. **Test komutu:** `for f in test/*_test.rb; do ruby "$f"; done` (veya her dosyayı tek tek `ruby test/x_test.rb`).
9. **Çalıştırma:** `GEMINI_API_KEY=... ruby yenilik.rb`.
