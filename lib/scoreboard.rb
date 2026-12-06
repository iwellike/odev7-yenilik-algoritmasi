# Oyunlaştırma: kullanıcının seçimini, modelin olasılık sıralamasındaki
# konumuyla karşılaştırıp ceza puanı hesaplar ve renkli bir karne basar.
class Scoreboard
  Entry = Struct.new(:adim, :soru, :kullanici_id, :kullanici_ad, :olasiliklar,
                      :siralama, :rank, :ceza, :latency_ms, :dusuk_guven, keyword_init: true)

  RENK = { kirmizi: 31, yesil: 32, sari: 33, mavi: 36 }.freeze
  GENERATIVE_LLM_MS_ARALIGI = "3.000–329.000 ms".freeze # Kaynak: typesafe.ai/blog (README'de atıf)

  def initialize
    @entries = []
  end

  # decision: DecisionClient::Decision, secenekler: aynı turdaki opsiyon listesi
  def kaydet(adim:, soru:, kullanici_id:, secenekler:, decision:)
    siralama = decision.olasiliklar.sort_by { |_id, p| -p }
    rank = siralama.index { |id, _p| id == kullanici_id } + 1
    ceza = (rank - 1) * 2
    kullanici_ad = secenekler.find { |s| s[:id] == kullanici_id }[:ad]

    entry = Entry.new(adim: adim, soru: soru, kullanici_id: kullanici_id, kullanici_ad: kullanici_ad,
                       olasiliklar: decision.olasiliklar, siralama: siralama, rank: rank, ceza: ceza,
                       latency_ms: decision.latency_ms, dusuk_guven: decision.dusuk_guven)
    @entries << entry
    entry
  end

  def toplam_ceza
    @entries.sum(&:ceza)
  end

  def toplam_puan
    [@entries.size * 10 - toplam_ceza, 0].max
  end

  def rozet
    return "Çırak 🔰" if @entries.empty?

    oran = toplam_puan.to_f / (@entries.size * 10)
    case oran
    when 1.0 then "Altın Sezgi 🥇"
    when 0.8..1.0 then "Gümüş Sezgi 🥈"
    when 0.5..0.8 then "Bronz Sezgi 🥉"
    else "Çırak 🔰"
    end
  end

  def karne(secenekler_sozlugu, out: $stdout)
    out.puts
    out.puts boya("══════════ KARNE ══════════", :mavi)
    @entries.each do |e|
      secenekler = secenekler_sozlugu[e.adim]
      top_id, top_p = e.siralama.first
      top_ad = secenekler.find { |s| s[:id] == top_id }[:ad]
      ikinci = e.siralama[1]

      out.puts boya("#{e.adim}: #{e.soru}", :sari)
      renk = e.rank == 1 ? :yesil : :kirmizi
      satir = "  Model %#{(top_p * 100).round} #{top_ad} dedi"
      if ikinci
        ikinci_ad = secenekler.find { |s| s[:id] == ikinci[0] }[:ad]
        satir += " (2. güçlü: %#{(ikinci[1] * 100).round} #{ikinci_ad})"
      end
      satir += ". Sen #{e.kullanici_ad} dedin → #{e.ceza} ceza puanı."
      out.puts boya(satir, renk)
      out.puts boya("  ⚠ fail-closed uyarısı: model kararsızdı (düşük güven)", :sari) if e.dusuk_guven
      out.puts "  Model yanıt süresi: #{e.latency_ms} ms (karşılaştırma: tipik üretken LLM #{GENERATIVE_LLM_MS_ARALIGI})"
    end
    out.puts boya("Toplam: #{toplam_puan}/#{@entries.size * 10} puan · Rozet: #{rozet}", :mavi)
    out.puts boya("════════════════════════════", :mavi)
  end

  private

  def boya(metin, renk)
    "\e[#{RENK.fetch(renk)}m#{metin}\e[0m"
  end
end
