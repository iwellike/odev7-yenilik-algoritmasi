require_relative "olcum"

# Canlı sunum için giriş noktası: sentetik logu üretir, Jev'in her yeni
# aktörü sınıflandırışını (karar süresi ms dahil) anlık basar, sonunda
# öncesi/sonrası karşılaştırmasını ve karneyi gösterir.
class CLI
  def initialize(decision_client:, output: $stdout)
    @decision_client = decision_client
    @out = output
  end

  def run(seed: rand(100_000))
    @out.puts "Sentetik istek logu üretiliyor (seed=#{seed})..."
    @out.puts "\nJev'in canlı sınıflandırma kararları (aktör başına bir kez):"

    on_karar = lambda do |ip, sinif, decision|
      guven_notu = decision.dusuk_guven ? " ⚠ düşük güven" : ""
      @out.puts "  #{ip} → #{sinif} (#{decision.latency_ms} ms#{guven_notu})"
    end

    sonuc = Olcum.kosu(seed: seed, decision_client: @decision_client, on_karar: on_karar)
    karne(sonuc)
  end

  private

  def karne(sonuc)
    @out.puts
    @out.puts "══════════ ÖNCESİ (Sabit Eşik, TRIZ yok) ══════════"
    @out.puts "  Kötü bot engelleme oranı:            %#{sonuc.once_kotu_bot_engelleme}"
    @out.puts "  Meşru insan yanlış-engelleme oranı:  %#{sonuc.once_insan_yanlis_engelleme}"
    @out.puts
    @out.puts "══════════ SONRASI (Yerel Kalite #3 + Geri Besleme #23) ══════════"
    @out.puts "  Kötü bot engelleme oranı:            %#{sonuc.sonra_kotu_bot_engelleme}"
    @out.puts "  Meşru insan yanlış-engelleme oranı:  %#{sonuc.sonra_insan_yanlis_engelleme}"
    @out.puts "  Jev ortalama karar süresi:           #{sonuc.sonra_ortalama_ms} ms"
    @out.puts "  Karne: #{sonuc.scoreboard.toplam_puan}/#{sonuc.scoreboard.azami_puan} puan · Rozet: #{sonuc.scoreboard.rozet}"
    @out.puts "════════════════════════════════════════════════════════════════"
  end
end
