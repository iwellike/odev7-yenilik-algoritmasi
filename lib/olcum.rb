require_relative "istek_uretici"
require_relative "rate_limiter"
require_relative "scoreboard"

# Öncesi/sonrası ölçümü: aynı sentetik log üzerinde SabitLimiter (TRIZ'siz)
# ile YerelGeriBesleyenLimiter (Jev + TRIZ #3/#23) karşılaştırılır.
module Olcum
  Sonuc = Struct.new(:seed, :once_kotu_bot_engelleme, :once_insan_yanlis_engelleme,
                      :sonra_kotu_bot_engelleme, :sonra_insan_yanlis_engelleme,
                      :sonra_ortalama_ms, :scoreboard, keyword_init: true)

  def self.kosu(seed:, decision_client:, on_karar: ->(*) {})
    istekler = IstekUretici.uret(seed: seed)

    once = SabitLimiter.new
    once_sonuclar = istekler.map { |istek| [istek, once.degerlendir(istek)] }

    sonra = YerelGeriBesleyenLimiter.new(decision_client: decision_client, on_karar: on_karar)
    scoreboard = Scoreboard.new
    sonra_sonuclar = istekler.map do |istek|
      sonuc = sonra.degerlendir(istek)
      scoreboard.kaydet(istek, sonuc)
      [istek, sonuc]
    end

    Sonuc.new(
      seed: seed,
      once_kotu_bot_engelleme: engelleme_orani(once_sonuclar, :kotu_bot),
      once_insan_yanlis_engelleme: engelleme_orani(once_sonuclar, :insan),
      sonra_kotu_bot_engelleme: engelleme_orani(sonra_sonuclar, :kotu_bot),
      sonra_insan_yanlis_engelleme: engelleme_orani(sonra_sonuclar, :insan),
      sonra_ortalama_ms: scoreboard.ortalama_latency_ms,
      scoreboard: scoreboard
    )
  end

  # Bir türden gelen isteklerin yüzde kaçı engellendi. kotu_bot için bu
  # "engelleme oranı" (iyileşen parametre), insan için "yanlış-engelleme
  # oranı"dır (bozulan parametre) — aynı hesap, farklı yorum.
  def self.engelleme_orani(sonuclar, tur)
    ilgili = sonuclar.select { |istek, _| istek.gercek_tur == tur }
    return 0.0 if ilgili.empty?

    (ilgili.count { |_, s| s[:engellendi_mi] }.to_f / ilgili.size * 100).round(1)
  end
end
