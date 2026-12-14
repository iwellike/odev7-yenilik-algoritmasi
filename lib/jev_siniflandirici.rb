require "yaml"
require_relative "decision_client"

# Jev'in (System 1 karar modeli) kendi karar noktası: BU isteği kim gönderiyor?
# TRIZ #3 Yerel Kalite burada başlar — RateLimiter, bu sınıflandırmaya göre
# sınıfa özel bir eşik (yerel kalite) uygular. Serbest metin yok, kapalı
# seçenek kümesi data/siniflar.yml'de durur ve "Hiçbiri" içerir (fail-closed).
module JevSiniflandirici
  VERI_YOLU = File.expand_path("../data/siniflar.yml", __dir__)

  SECENEKLER = YAML.safe_load_file(VERI_YOLU)["secenekler"].map do |s|
    { id: s.fetch("id"), ad: s.fetch("ad").to_sym, aciklama: s.fetch("aciklama") }
  end.freeze

  def self.siniflandir(decision_client, istek)
    baglam = "İstek hızı: son dakikada #{istek.istek_sayisi_son_dk} istek. " \
             "API anahtarı: #{istek.api_key_var_mi ? 'var' : 'yok'}. " \
             "User-Agent bilinen bot imzasıyla eşleşiyor mu: #{istek.bilinen_bot_ua ? 'evet' : 'hayır'}."

    decision = decision_client.decide(soru: "Bu isteği kim gönderiyor?", secenekler: SECENEKLER, baglam: baglam)
    sinif = SECENEKLER.find { |s| s[:id] == decision.secilen_id }.fetch(:ad)
    [sinif, decision]
  end
end
