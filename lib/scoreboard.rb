# Oyunlaştırma: Jev'in her kararını, o kararın gerçek dünyadaki sonucuna göre
# maliyetlendirir. En pahalı iki hata, tam olarak ödevin çelişkisidir: meşru
# insanın engellenmesi ve kötü botun kaçması.
class Scoreboard
  Entry = Struct.new(:gercek_tur, :sinif, :engellendi_mi, :ceza, :latency_ms, keyword_init: true)

  PUAN_BASI = 5

  def initialize
    @entries = []
  end

  def kaydet(istek, sonuc)
    entry = Entry.new(gercek_tur: istek.gercek_tur, sinif: sonuc[:sinif], engellendi_mi: sonuc[:engellendi_mi],
                       ceza: ceza_hesapla(istek.gercek_tur, sonuc[:sinif], sonuc[:engellendi_mi]),
                       latency_ms: sonuc[:latency_ms])
    @entries << entry
    entry
  end

  def toplam_ceza
    @entries.sum(&:ceza)
  end

  def azami_puan
    @entries.size * PUAN_BASI
  end

  def toplam_puan
    [azami_puan - toplam_ceza, 0].max
  end

  def rozet
    return "Çırak 🔰" if @entries.empty?

    oran = toplam_puan.to_f / azami_puan
    case oran
    when 1.0 then "Altın Sezgi 🥇"
    when 0.8..1.0 then "Gümüş Sezgi 🥈"
    when 0.5..0.8 then "Bronz Sezgi 🥉"
    else "Çırak 🔰"
    end
  end

  def ortalama_latency_ms
    olcumlu = @entries.reject { |e| e.latency_ms.zero? }
    return 0 if olcumlu.empty?

    (olcumlu.sum(&:latency_ms) / olcumlu.size.to_f).round
  end

  private

  # Sıra önemli: en pahalı/özgül kural önce.
  def ceza_hesapla(gercek_tur, sinif, engellendi_mi)
    return 1 if sinif == :hicbiri
    return 5 if gercek_tur == :insan && engellendi_mi
    return 5 if gercek_tur == :kotu_bot && !engellendi_mi
    return 2 if gercek_tur == :iyi_bot && engellendi_mi

    0
  end
end
