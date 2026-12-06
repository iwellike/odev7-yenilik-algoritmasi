require "minitest/autorun"
require "stringio"
require_relative "../lib/scoreboard"
require_relative "../lib/decision_client"

class ScoreboardTest < Minitest::Test
  SECENEKLER = [
    { id: "A", ad: "Önbellekleme" },
    { id: "B", ad: "Paralelleştirme" },
    { id: "C", ad: "Diğer" },
  ].freeze

  def decision(olasiliklar, dusuk_guven: false)
    DecisionClient::Decision.new(secilen_id: olasiliklar.max_by { |_, p| p }.first,
                                  olasiliklar: olasiliklar, latency_ms: 100, dusuk_guven: dusuk_guven)
  end

  def test_rank_1_sifir_ceza_puani
    sb = Scoreboard.new
    d = decision({ "A" => 0.8, "B" => 0.15, "C" => 0.05 })
    entry = sb.kaydet(adim: "x", soru: "s", kullanici_id: "A", secenekler: SECENEKLER, decision: d)

    assert_equal 1, entry.rank
    assert_equal 0, entry.ceza
    assert_equal 10, sb.toplam_puan
  end

  def test_rank_2_iki_ceza_puani_ornegi
    # Ödev metnindeki örnek: model %80 A dedi, 2. güçlü %15 B. Kullanıcı B dedi -> 2 ceza.
    sb = Scoreboard.new
    d = decision({ "A" => 0.80, "B" => 0.15, "C" => 0.05 })
    entry = sb.kaydet(adim: "x", soru: "s", kullanici_id: "B", secenekler: SECENEKLER, decision: d)

    assert_equal 2, entry.rank
    assert_equal 2, entry.ceza
    assert_equal 8, sb.toplam_puan
  end

  def test_toplam_puan_sifirin_altina_dusmez
    sb = Scoreboard.new
    d = decision({ "A" => 0.9, "B" => 0.09, "C" => 0.01 })
    sb.kaydet(adim: "x", soru: "s", kullanici_id: "C", secenekler: SECENEKLER, decision: d)

    assert_operator sb.toplam_puan, :>=, 0
  end

  def test_rozet_tam_puanda_altin
    sb = Scoreboard.new
    d = decision({ "A" => 0.8, "B" => 0.15, "C" => 0.05 })
    sb.kaydet(adim: "x", soru: "s", kullanici_id: "A", secenekler: SECENEKLER, decision: d)

    assert_equal "Altın Sezgi 🥇", sb.rozet
  end

  def test_karne_cikti_icerir
    sb = Scoreboard.new
    d = decision({ "A" => 0.8, "B" => 0.15, "C" => 0.05 })
    sb.kaydet(adim: "Adım X", soru: "soru?", kullanici_id: "B", secenekler: SECENEKLER, decision: d)

    out = StringIO.new
    sb.karne({ "Adım X" => SECENEKLER }, out: out)

    assert_match(/2 ceza puanı/, out.string)
    assert_match(/Adım X/, out.string)
  end
end
