#!/usr/bin/env ruby
# Yazılım Mühendisliği için Yenilik Algoritması — Ruby CLI
# Niyet -> Problem -> Çelişki -> TRIZ Çözüm -> Karne (System 1 karar modeli ile kıyas)
require_relative "lib/decision_client"
require_relative "lib/cli"

begin
  client = DecisionClient.new
rescue KeyError
  warn "GEMINI_API_KEY ortam değişkeni bulunamadı. Ayarlamadan çalıştırılamaz:"
  warn '  Windows (PowerShell): $env:GEMINI_API_KEY = "..."'
  warn "  macOS/Linux:          export GEMINI_API_KEY=..."
  exit 1
end

CLI.new(decision_client: client).run
