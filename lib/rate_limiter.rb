require_relative "jev_siniflandirici"

# Öncesi: tek, sabit eşik — herkese aynı kural, sınıflandırma yok, TRIZ yok.
# Çelişkinin kaynağı budur: eşik ne olursa olsun ya kötü bot sızar ya da
# hızlı/meşru insan yanlışlıkla engellenir.
class SabitLimiter
  SABIT_ESIK = 30

  def degerlendir(istek)
    { engellendi_mi: istek.istek_sayisi_son_dk > SABIT_ESIK, sinif: nil, latency_ms: 0, dusuk_guven: false }
  end
end

# Sonrası: TRIZ #3 Yerel Kalite (Jev'in sınıfına özel eşik) + #23 Geri Besleme
# (IP'nin ihlal geçmişine göre eşik daralır). Jev "Hiçbiri" derse ESIKLER'de
# karşılığı olmadığından sabit eşiğe düşer — cevap uydurmaz, fail-closed.
# Aynı IP'den gelen tekrar istekler Jev'e tekrar sorulmaz (sınıf IP başına
# önbelleklenir): hem gerçekçi (bir aktörün türü zamanla değişmez) hem ucuz
# (API çağrısı istek başına değil, aktör başına).
class YerelGeriBesleyenLimiter
  ESIKLER = { insan: 50, iyi_bot: 160, kotu_bot: 15 }.freeze
  GERI_BESLEME_CEZASI = 10
  MIN_ESIK = 5

  def initialize(decision_client:, on_karar: ->(*) {})
    @decision_client = decision_client
    @on_karar = on_karar
    @siniflar = {}
    @ihlal_sayisi = Hash.new(0)
  end

  def degerlendir(istek)
    kayit = siniflandirma_icin(istek)
    taban_esik = ESIKLER.fetch(kayit[:sinif], SabitLimiter::SABIT_ESIK)
    efektif_esik = [taban_esik - @ihlal_sayisi[istek.ip] * GERI_BESLEME_CEZASI, MIN_ESIK].max

    engellendi_mi = istek.istek_sayisi_son_dk > efektif_esik
    @ihlal_sayisi[istek.ip] += 1 if engellendi_mi

    { engellendi_mi: engellendi_mi, sinif: kayit[:sinif], latency_ms: kayit[:latency_ms],
      dusuk_guven: kayit[:dusuk_guven], efektif_esik: efektif_esik }
  end

  private

  def siniflandirma_icin(istek)
    @siniflar[istek.ip] ||= begin
      sinif, decision = JevSiniflandirici.siniflandir(@decision_client, istek)
      kayit = { sinif: sinif, latency_ms: decision.latency_ms, dusuk_guven: decision.dusuk_guven }
      @on_karar.call(istek.ip, sinif, decision)
      kayit
    end
  end
end
