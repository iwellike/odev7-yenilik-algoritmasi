# Sentetik istek logu: her "aktör" (IP) sabit bir gerçek-tür ve kişisel hız
# aralığına sahiptir, birden fazla istek gönderir — aynı IP'den tekrar eden
# istekler olmadan geri besleme (#23) ilkesinin ihlal geçmişi biriktirmesi
# mümkün olmaz. gercek_tur yalnız ölçüm/karne içindir, Jev'e asla gönderilmez.
module IstekUretici
  Istek = Struct.new(:ip, :istek_sayisi_son_dk, :api_key_var_mi, :bilinen_bot_ua, :gercek_tur, keyword_init: true)

  AKTOR_PROFILLERI = {
    insan: { adet: 14, hiz: (1..45), api_key: [true, false], bot_ua: false },
    iyi_bot: { adet: 5, hiz: (50..150), api_key: [true], bot_ua: true },
    kotu_bot: { adet: 5, hiz: (20..200), api_key: [false], bot_ua: false },
  }.freeze

  ISTEK_ARALIGI = (2..5)

  def self.uret(seed:)
    rng = Random.new(seed)
    aktorler = AKTOR_PROFILLERI.flat_map do |tur, profil|
      Array.new(profil[:adet]) { |i| { ip: "#{tur}-#{i}", tur: tur, hiz: profil[:hiz], api_key: profil[:api_key], bot_ua: profil[:bot_ua] } }
    end

    istekler = aktorler.flat_map do |aktor|
      Array.new(rng.rand(ISTEK_ARALIGI)) do
        Istek.new(
          ip: aktor[:ip],
          istek_sayisi_son_dk: rng.rand(aktor[:hiz]),
          api_key_var_mi: aktor[:api_key].sample(random: rng),
          bilinen_bot_ua: aktor[:bot_ua],
          gercek_tur: aktor[:tur]
        )
      end
    end

    istekler.shuffle(random: rng)
  end
end
