import Config

# Allow `Bank.Server.reset_for_tests/0` only when running `mix test`
config :bank, enable_test_reset: config_env() == :test
