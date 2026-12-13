# frozen_string_literal: true

module Helpers
  module_function

  def pre_request_actions
    nil
  end

  def decode_payload(token)
    JWT.decode(token, Rails.application.credentials.secret_jwt_encryption_key, true)[0]
  end

  def slice_attrs(object, *attributes_array)
    object.reload.attributes.symbolize_keys.slice(*attributes_array)
  end

  def match_validation_errors(operation_result, error_messages)
    ctx = operation_result.failure[:ctx]
    errors = ctx['errors'] || ctx['contract.default'].errors.messages
    expect(operation_result).to be_failure
    expect(errors).to match error_messages
  end

  def broadcasted_message(stream, index = 0)
    ::ActionCable.server.pubsub.broadcasts(stream)[index]
  end

  def expect_notifier(who, to_receive:, with: nil, receive_times: 1)
    mailer_double = double(who) # rubocop:disable RSpec/VerifiedDoubles
    if with
      expect(who).to receive(to_receive).exactly(receive_times).times.with(*with).and_return(mailer_double)
    else
      expect(who).to receive(to_receive).exactly(receive_times).times.and_return(mailer_double)
    end
    expect(mailer_double).to receive(:deliver_later).exactly(receive_times).times.with(no_args).and_return(true)
  end
end
