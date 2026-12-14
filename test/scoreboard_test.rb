require "minitest/autorun"
require_relative "../lib/scoreboard"
require_relative "../lib/istek_uretici"

class ScoreboardTest < Minitest::Test
  def istek(gercek_tur)
    IstekUretici::Istek.new(ip: "x", istek_sayisi_son_dk: 0, api_key_var_mi: false, bilinen_bot_ua: false, gercek_tur: gercek_tur)
  end

  def sonuc(sinif:, engellendi_mi:)
    { sinif: sinif, engellendi_mi: engellendi_mi, latency_ms: 10 }
  end

  def test_dogru_karar_sifir_ceza
    sb = Scoreboard.new
    entry = sb.kaydet(istek(:insan), sonuc(sinif: :insan, engellendi_mi: false))

    assert_equal 0, entry.ceza
    assert_equal 5, sb.toplam_puan
  end

  def test_mesru_insan_engellenirse_en_agir_ceza
    sb = Scoreboard.new
    entry = sb.kaydet(istek(:insan), sonuc(sinif: :insan, engellendi_mi: true))

    assert_equal 5, entry.ceza
  end

  def test_kotu_bot_kacarsa_en_agir_ceza
    sb = Scoreboard.new
    entry = sb.kaydet(istek(:kotu_bot), sonuc(sinif: :kotu_bot, engellendi_mi: false))

    assert_equal 5, entry.ceza
  end

  def test_iyi_bot_engellenirse_orta_ceza
    sb = Scoreboard.new
    entry = sb.kaydet(istek(:iyi_bot), sonuc(sinif: :iyi_bot, engellendi_mi: true))

    assert_equal 2, entry.ceza
  end

  def test_hicbiri_kucuk_sabit_ceza
    sb = Scoreboard.new
    entry = sb.kaydet(istek(:insan), sonuc(sinif: :hicbiri, engellendi_mi: false))

    assert_equal 1, entry.ceza
  end

  def test_toplam_puan_sifirin_altina_dusmez
    sb = Scoreboard.new
    sb.kaydet(istek(:insan), sonuc(sinif: :insan, engellendi_mi: true))

    assert_operator sb.toplam_puan, :>=, 0
  end

  def test_rozet_tam_puanda_altin
    sb = Scoreboard.new
    sb.kaydet(istek(:insan), sonuc(sinif: :insan, engellendi_mi: false))

    assert_equal "Altın Sezgi 🥇", sb.rozet
  end
end
