require "minitest/autorun"
require_relative "../lib/jev_siniflandirici"
require_relative "fake_decision_client"

class JevSiniflandiriciTest < Minitest::Test
  SORU = "Bu isteği kim gönderiyor?"

  def istek
    Struct.new(:istek_sayisi_son_dk, :api_key_var_mi, :bilinen_bot_ua, keyword_init: true)
          .new(istek_sayisi_son_dk: 10, api_key_var_mi: false, bilinen_bot_ua: false)
  end

  def test_model_a_derse_insan_doner
    client = FakeDecisionClient.new(olasiliklar_by_soru: { SORU => { "A" => 0.9, "B" => 0.05, "C" => 0.03, "D" => 0.02 } })

    sinif, decision = JevSiniflandirici.siniflandir(client, istek)

    assert_equal :insan, sinif
    assert_equal "A", decision.secilen_id
  end

  def test_model_c_derse_kotu_bot_doner
    client = FakeDecisionClient.new(olasiliklar_by_soru: { SORU => { "A" => 0.1, "B" => 0.1, "C" => 0.7, "D" => 0.1 } })

    sinif, = JevSiniflandirici.siniflandir(client, istek)

    assert_equal :kotu_bot, sinif
  end

  def test_model_hicbiri_derse_hicbiri_doner
    client = FakeDecisionClient.new(olasiliklar_by_soru: { SORU => { "A" => 0.2, "B" => 0.2, "C" => 0.2, "D" => 0.4 } })

    sinif, = JevSiniflandirici.siniflandir(client, istek)

    assert_equal :hicbiri, sinif
  end
end
