require "minitest/autorun"
require_relative "../lib/istek_uretici"

class IstekUreticiTest < Minitest::Test
  def test_ayni_seed_ayni_logu_uretir
    a = IstekUretici.uret(seed: 42)
    b = IstekUretici.uret(seed: 42)

    assert_equal a, b
  end

  def test_farkli_seed_farkli_log_uretebilir
    a = IstekUretici.uret(seed: 1)
    b = IstekUretici.uret(seed: 2)

    refute_equal a, b
  end

  def test_her_aktor_profili_dogru_turde_istek_uretir
    istekler = IstekUretici.uret(seed: 7)

    istekler.each do |istek|
      profil = IstekUretici::AKTOR_PROFILLERI.fetch(istek.gercek_tur)
      assert_includes profil[:hiz], istek.istek_sayisi_son_dk
      assert_includes profil[:api_key], istek.api_key_var_mi
      assert_equal profil[:bot_ua], istek.bilinen_bot_ua
    end
  end

  def test_uc_turun_de_en_az_bir_istegi_var
    istekler = IstekUretici.uret(seed: 7)
    turler = istekler.map(&:gercek_tur).uniq

    assert_equal %i[insan iyi_bot kotu_bot].sort, turler.sort
  end
end
