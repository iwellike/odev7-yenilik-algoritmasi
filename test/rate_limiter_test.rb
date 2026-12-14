require "minitest/autorun"
require_relative "../lib/rate_limiter"
require_relative "../lib/istek_uretici"
require_relative "fake_decision_client"

class RateLimiterTest < Minitest::Test
  SORU = "Bu isteği kim gönderiyor?"

  def istek(ip: "1.1.1.1", hiz: 10, gercek_tur: :insan)
    IstekUretici::Istek.new(ip: ip, istek_sayisi_son_dk: hiz, api_key_var_mi: false, bilinen_bot_ua: false, gercek_tur: gercek_tur)
  end

  def test_sabit_limiter_esik_altinda_gecer_ustunde_engeller
    limiter = SabitLimiter.new

    refute limiter.degerlendir(istek(hiz: SabitLimiter::SABIT_ESIK))[:engellendi_mi]
    assert limiter.degerlendir(istek(hiz: SabitLimiter::SABIT_ESIK + 1))[:engellendi_mi]
  end

  def test_yerel_kalite_insan_sinifinda_sabitten_daha_yuksek_esik_kullanir
    client = FakeDecisionClient.new(olasiliklar_by_soru: { SORU => { "A" => 0.9, "B" => 0.03, "C" => 0.03, "D" => 0.04 } })
    limiter = YerelGeriBesleyenLimiter.new(decision_client: client)

    # Sabit eşiğin (30) üstünde ama insan için ayrılan eşiğin (50) altında:
    # yerel kalite olmasaydı bu istek yanlışlıkla engellenirdi.
    sonuc = limiter.degerlendir(istek(hiz: 40, gercek_tur: :insan))

    assert_equal :insan, sonuc[:sinif]
    refute sonuc[:engellendi_mi]
  end

  def test_hicbiri_durumunda_sabit_esige_duser_fail_closed
    client = FakeDecisionClient.new(olasiliklar_by_soru: { SORU => { "A" => 0.2, "B" => 0.2, "C" => 0.2, "D" => 0.4 } })
    limiter = YerelGeriBesleyenLimiter.new(decision_client: client)

    sonuc = limiter.degerlendir(istek(hiz: SabitLimiter::SABIT_ESIK + 1))

    assert_equal :hicbiri, sonuc[:sinif]
    assert_equal SabitLimiter::SABIT_ESIK, sonuc[:efektif_esik]
    assert sonuc[:engellendi_mi]
  end

  def test_gecikme_icinde_ayni_ip_jev_e_tekrar_sorulmaz
    sorulma_sayisi = 0
    client = FakeDecisionClient.new(olasiliklar_by_soru: { SORU => { "A" => 0.9, "B" => 0.03, "C" => 0.03, "D" => 0.04 } })
    client.define_singleton_method(:decide) do |**kwargs|
      sorulma_sayisi += 1
      DecisionClient::Decision.new(secilen_id: "A", olasiliklar: { "A" => 0.9 }, latency_ms: 1, dusuk_guven: false)
    end
    limiter = YerelGeriBesleyenLimiter.new(decision_client: client)

    limiter.degerlendir(istek(ip: "9.9.9.9", hiz: 10))
    limiter.degerlendir(istek(ip: "9.9.9.9", hiz: 15))

    assert_equal 1, sorulma_sayisi
  end

  def test_geri_besleme_tekrarlanan_ihlalde_esigi_daraltir
    client = FakeDecisionClient.new(olasiliklar_by_soru: { SORU => { "A" => 0.1, "B" => 0.1, "C" => 0.7, "D" => 0.1 } })
    limiter = YerelGeriBesleyenLimiter.new(decision_client: client)
    ip = "6.6.6.6"

    ilk = limiter.degerlendir(istek(ip: ip, hiz: 20, gercek_tur: :kotu_bot))
    ikinci = limiter.degerlendir(istek(ip: ip, hiz: 20, gercek_tur: :kotu_bot))

    assert ilk[:engellendi_mi]
    assert_operator ikinci[:efektif_esik], :<, ilk[:efektif_esik]
  end
end
