# frozen_string_literal: true

# The configured redis store is built at boot, before specs stub Redis, so sessions would need a live server.
RSpec.configure do |config|
  config.before(:each, type: :request) do
    JWTSessions.token_store = :memory
  end
end
