require_relative "../lib/decision_client"

# Ağsız test çifti: gerçek DecisionClient ile aynı arayüzü (decide) sunar,
# ama sabit bir olasılık dağılımı döndürür. Testler Gemini'ye bağlanmaz.
class FakeDecisionClient
  def initialize(olasiliklar_by_soru: {}, latency_ms: 42, dusuk_guven: false)
    @olasiliklar_by_soru = olasiliklar_by_soru
    @latency_ms = latency_ms
    @dusuk_guven = dusuk_guven
  end

  def decide(soru:, secenekler:, baglam: nil)
    olasiliklar = @olasiliklar_by_soru[soru] || esit_dagilim(secenekler)
    DecisionClient::Decision.new(
      secilen_id: olasiliklar.max_by { |_id, p| p }.first,
      olasiliklar: olasiliklar,
      latency_ms: @latency_ms,
      dusuk_guven: @dusuk_guven
    )
  end

  private

  def esit_dagilim(secenekler)
    p = (1.0 / secenekler.size).round(4)
    secenekler.to_h { |s| [s[:id], p] }
  end
end
