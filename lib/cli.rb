require_relative "triz_matrix"
require_relative "scoreboard"

# 4 adımlı akışı yürütür: Niyet -> Problem -> Çelişki+Çözüm -> Karne.
# decision_client enjekte edilir (test'te network'süz sahte istemci kullanılır).
class CLI
  def initialize(decision_client:, input: $stdin, output: $stdout)
    @decision_client = decision_client
    @in = input
    @out = output
  end

  def run
    loop do
      oyna_bir_tur
      break unless tekrar_oyna?
    end
    @out.puts "\nGörüşmek üzere!"
  end

  private

  def oyna_bir_tur
    niyet = sor("Adım 1 — Niyetini / yaşadığın yazılım mühendisliği problemini anlat:")

    scoreboard = Scoreboard.new
    secenekler_sozlugu = {}

    problem = adim_sec(scoreboard, secenekler_sozlugu, adim: "Adım 2 (Problem)",
                        soru: "İyileştirmek istediğin problem hangisi?",
                        secenekler: TrizMatrix::PROBLEMS, baglam: niyet)

    celiskiler = TrizMatrix.contradictions_for(problem[:id])
    celiski = adim_sec(scoreboard, secenekler_sozlugu, adim: "Adım 3a (Çelişki)",
                        soru: "\"#{problem[:ad]}\" problemini çözerken ne bozulur / negatif etkilenir?",
                        secenekler: celiskiler, baglam: niyet)

    adim_sec(scoreboard, secenekler_sozlugu, adim: "Adım 3b (TRIZ Çözüm)",
             soru: "\"#{celiski[:ad]}\" çelişkisini aşmak için hangi çözüm?",
             secenekler: TrizMatrix::SOLUTIONS, baglam: niyet)

    scoreboard.karne(secenekler_sozlugu, out: @out)
  end

  def adim_sec(scoreboard, secenekler_sozlugu, adim:, soru:, secenekler:, baglam:)
    @out.puts "\n#{adim}: #{soru}"
    secenekler.each { |s| @out.puts "  #{s[:id]}) #{s[:ad]}" }

    # Gerçek paralellik: model çağrısı, kullanıcı daha seçimini yaparken ayrı
    # bir thread'de başlar (Net::HTTP I/O beklerken GVL'i bırakır). Kullanıcı
    # kendi cevabını verene kadar modelin sonucunu göremez (thread.value burada
    # bloklar), ama ikisi aynı anda "düşünüyor" olur — tıpkı ödev metnindeki
    # "paralelde karar modeli de seçimini yapar" tarifi gibi.
    model_thread = Thread.new { @decision_client.decide(soru: soru, secenekler: secenekler, baglam: baglam) }

    secilen_id = sor_secim(secenekler)
    secenekler_sozlugu[adim] = secenekler

    decision = model_thread.value
    scoreboard.kaydet(adim: adim, soru: soru, kullanici_id: secilen_id, secenekler: secenekler, decision: decision)

    secenekler.find { |s| s[:id] == secilen_id }
  end

  def sor(metin)
    @out.print "#{metin}\n> "
    @in.gets&.strip.to_s
  end

  def sor_secim(secenekler, etiket: "Seçimin (harf)")
    gecerli = secenekler.map { |s| s[:id] }
    loop do
      @out.print "#{etiket}: "
      cevap = @in.gets&.strip.to_s.upcase
      return cevap if gecerli.include?(cevap)

      @out.puts "Geçersiz seçim, lütfen #{gecerli.join(', ')} arasından seç."
    end
  end

  def tekrar_oyna?
    @out.print "\nBaşka bir senaryo denemek ister misin? (e/h): "
    @in.gets&.strip.to_s.downcase.start_with?("e")
  end
end
