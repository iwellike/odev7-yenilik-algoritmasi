require "minitest/autorun"
require "stringio"
require_relative "../lib/cli"
require_relative "fake_decision_client"

class CliTest < Minitest::Test
  def test_tam_tur_karne_basar_ve_sorulmayan_asamalari_atlamaz
    girdi = StringIO.new("Uygulamam çok yavaş\nA\nA\nA\nh\n")
    cikti = StringIO.new
    client = FakeDecisionClient.new

    CLI.new(decision_client: client, input: girdi, output: cikti).run

    assert_match(/KARNE/, cikti.string)
    assert_match(/Toplam: \d+\/30 puan/, cikti.string)
    assert_match(/Görüşmek üzere/, cikti.string)
  end

  def test_gecersiz_secim_tekrar_sorar
    girdi = StringIO.new("niyet\nZZ\nA\nA\nA\nh\n")
    cikti = StringIO.new
    client = FakeDecisionClient.new

    CLI.new(decision_client: client, input: girdi, output: cikti).run

    assert_match(/Geçersiz seçim/, cikti.string)
  end
end
