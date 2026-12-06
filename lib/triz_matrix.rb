# Sabit problem / çelişki / TRIZ çözüm aday kümeleri.
# Her seçenek kümesi, Jev tarzı System 1 karar modellerinin ihtiyaç duyduğu
# "kapalı seçenek kümesi"dir: serbest metin yok, her adayın bir kimliği var.
module TrizMatrix
  OTHER_ID = "F"

  PROBLEMS = [
    { id: "A", ad: "Performans / Yavaşlık",
      aciklama: "Uygulama veya isteklerin yanıt süresi kullanıcı için çok yavaş." },
    { id: "B", ad: "Code Review Darboğazı",
      aciklama: "AI ile üretilen kod hacmi insan incelemesinin kapasitesini aşıyor." },
    { id: "C", ad: "Teknik Borç / Kod Tekrarı",
      aciklama: "Zamanla biriken kopya kod ve tutarsız desenler bakımı zorlaştırıyor." },
    { id: "D", ad: "Ölçeklenemeyen Altyapı",
      aciklama: "Artan trafik veya veri hacminde sistem darboğaz veriyor." },
    { id: "E", ad: "Güvenilmez Dış Bağımlılık",
      aciklama: "Üçüncü parti servis/kütüphane kesintisi veya sürüm uyumsuzluğu sistemi kırıyor." },
    { id: OTHER_ID, ad: "Diğer / Hiçbiri",
      aciklama: "Yukarıdakilerin hiçbiri niyetimi tam karşılamıyor." },
  ].freeze

  # Her problem için "bunu çözerken ne bozulur?" (TRIZ çelişkisi) adayları.
  CONTRADICTIONS = {
    "A" => [
      { id: "A", ad: "Bellek / Kaynak Kullanımı Artar" },
      { id: "B", ad: "Kod Karmaşıklığı Artar" },
      { id: "C", ad: "Veri Tutarlılığı Bozulur (stale/eski veri)" },
      { id: "D", ad: "Altyapı Maliyeti Artar" },
      { id: "E", ad: "Test Edilebilirlik Zorlaşır" },
      { id: OTHER_ID, ad: "Diğer / Hiçbiri" },
    ],
    "B" => [
      { id: "A", ad: "İnceleme Kalitesi Düşer" },
      { id: "B", ad: "Teslim Hızı Yavaşlar" },
      { id: "C", ad: "İnceleyen Üzerinde Bilişsel Yük Artar" },
      { id: "D", ad: "Güven Azalır (körleme onay riski)" },
      { id: "E", ad: "Ekip İçi Sorumluluk Dağılır" },
      { id: OTHER_ID, ad: "Diğer / Hiçbiri" },
    ],
    "C" => [
      { id: "A", ad: "Yeni Özellik Geliştirme Yavaşlar" },
      { id: "B", ad: "Soyutlama Katmanı Şişer" },
      { id: "C", ad: "Ekip Bağımlılığı (tek kişi bilgisi) Artar" },
      { id: "D", ad: "Regresyon Riski Artar" },
      { id: "E", ad: "Derleme/Test Süresi Uzar" },
      { id: OTHER_ID, ad: "Diğer / Hiçbiri" },
    ],
    "D" => [
      { id: "A", ad: "Tutarlılık (Consistency) Zayıflar" },
      { id: "B", ad: "İşletim Maliyeti Artar" },
      { id: "C", ad: "Hata Ayıklama Zorlaşır (dağıtık izleme)" },
      { id: "D", ad: "Gecikme (latency) Artar" },
      { id: "E", ad: "Operasyonel Karmaşıklık Artar" },
      { id: OTHER_ID, ad: "Diğer / Hiçbiri" },
    ],
    "E" => [
      { id: "A", ad: "Dışa Bağımlılık Artar (vendor lock-in)" },
      { id: "B", ad: "Bakım Yükü Artar" },
      { id: "C", ad: "Sürüm Uyumluluğu Riski Artar" },
      { id: "D", ad: "Hata Yalıtımı Zorlaşır" },
      { id: "E", ad: "Performans Öngörülemezliği Artar" },
      { id: OTHER_ID, ad: "Diğer / Hiçbiri" },
    ],
    OTHER_ID => [
      { id: "A", ad: "Belirsiz / Genel Etki" },
      { id: OTHER_ID, ad: "Diğer / Hiçbiri" },
    ],
  }.freeze

  # TRIZ ilkelerinden esinlenilmiş, yazılım mühendisliğine uyarlanmış ortak
  # çözüm aday havuzu (çelişki hangisi olursa olsun aynı araç kutusu sunulur).
  SOLUTIONS = [
    { id: "A", ad: "Önbellekleme (Caching)" },
    { id: "B", ad: "Paralelleştirme / Eşzamanlılık" },
    { id: "C", ad: "Kademeli Doğrulama (Progressive Validation)" },
    { id: "D", ad: "Soyutlama Katmanı (Abstraction Layer)" },
    { id: "E", ad: "Asenkron Kuyruk (Async Queue)" },
    { id: OTHER_ID, ad: "Diğer / Hiçbiri" },
  ].freeze

  def self.problem(id)
    PROBLEMS.find { |p| p[:id] == id }
  end

  def self.contradictions_for(problem_id)
    CONTRADICTIONS.fetch(problem_id, CONTRADICTIONS[OTHER_ID])
  end
end
