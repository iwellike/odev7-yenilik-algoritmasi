require_relative "lib/decision_client"
require_relative "lib/cli"

CLI.new(decision_client: DecisionClient.new).run
