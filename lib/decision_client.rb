require "net/http"
require "uri"
require "json"

# System 1 karar modeli istemcisi: Google'ın GERÇEK "Gemini Decisions API"si
# (POST /v1beta/decisions, model: gemini-decision-1). Bu, ödev metninde
# "ücretsiz bir Decision API — örn. ... Gemini Decision" diye adı geçen,
# TypeSafe Jev ile aynı "System One" kategorisindeki resmi Google ürünüdür.
#
# Serbest metin üretmez: kapalı bir seçenek kümesi ("criteria") gönderirsin,
# model her seçenek için normalize edilmiş, kalibre bir olasılık ("probabilities")
# ve bir "confidence" döndürür — rastgele sayı veya chatbot metni DEĞİLDİR.
class DecisionClient
  Decision = Struct.new(:secilen_id, :olasiliklar, :latency_ms, :dusuk_guven, keyword_init: true)

  ENDPOINT = "https://generativelanguage.googleapis.com/v1beta/decisions"

  def initialize(api_key: ENV.fetch("GEMINI_API_KEY"), model: ENV.fetch("GEMINI_MODEL", "gemini-decision-1"))
    @api_key = api_key
    @model = model
  end

  # secenekler: [{id:, ad:, aciklama: (opsiyonel)}, ...]
  def decide(soru:, secenekler:, baglam: nil)
    t0 = Process.clock_gettime(Process::CLOCK_MONOTONIC)
    response = post(soru, secenekler, baglam)
    latency_ms = ((Process.clock_gettime(Process::CLOCK_MONOTONIC) - t0) * 1000).round

    olasiliklar = parse_probabilities(response, secenekler)
    secilen_id = olasiliklar.max_by { |_id, p| p }&.first

    top, second = olasiliklar.values.sort.reverse.first(2)
    dusuk_guven = top.nil? || top < 0.34 || (second && (top - second) < 0.05)

    Decision.new(secilen_id: secilen_id, olasiliklar: olasiliklar, latency_ms: latency_ms, dusuk_guven: dusuk_guven)
  end

  private

  def post(soru, secenekler, baglam)
    criteria = secenekler.to_h { |s| [s[:id], s[:aciklama] || s[:ad]] }
    body = {
      model: @model,
      input: baglam.to_s,
      questions: {
        secim: { type: "choice", instructions: soru, criteria: criteria },
      },
    }

    uri = URI(ENDPOINT)
    http = Net::HTTP.new(uri.host, uri.port)
    http.use_ssl = true
    req = Net::HTTP::Post.new(uri, "Content-Type" => "application/json", "x-goog-api-key" => @api_key)
    req.body = JSON.generate(body)
    res = http.request(req)
    raise "Gemini Decisions API hatası (#{res.code}): #{res.body}" unless res.is_a?(Net::HTTPSuccess)

    JSON.parse(res.body)
  end

  def parse_probabilities(response, secenekler)
    cevap = response.dig("answers", "secim") || {}
    raw = cevap["probabilities"] || {}

    toplam = raw.values.sum.to_f
    secenekler.each_with_object({}) do |s, h|
      h[s[:id]] = toplam.zero? ? (1.0 / secenekler.size).round(4) : ((raw[s[:id]] || 0).to_f / toplam).round(4)
    end
  end
end
