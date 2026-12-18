# frozen_string_literal: true

RSpec.describe 'Api::V1::Users::Sessions', :dox do
  include ApiDoc::V1::Users::Session::Api

  let(:account) { create(:user_account, username: 'ana', phone: '+51999888777', password: 'secret123') }

  describe 'POST /api/v1/users/session' do
    include ApiDoc::V1::Users::Session::Create

    subject(:log_in) { post '/api/v1/users/session', params:, as: :json }

    let(:errors) { response.parsed_body['errors'] }

    before { account }

    context 'with username and password' do
      let(:params) { { type: 'username', username: 'ANA', password: 'SECRET123' } }

      it 'logs in case-insensitively and returns tokens' do
        log_in

        expect(response).to have_http_status(:created)
        expect(response.parsed_body.dig('meta', 'jwt', 'res', 'access')).to be_present
        expect(response.parsed_body.dig('meta', 'jwt', 'res', 'refresh')).to be_present
      end
    end

    context 'with phone and password' do
      let(:params) { { type: 'phone', phone: '+51999888777', password: 'secret123' } }

      it 'logs in' do
        log_in

        expect(response).to have_http_status(:created)
      end
    end

    context 'with a wrong password' do
      let(:params) { { type: 'username', username: 'ana', password: 'wrong' } }

      it 'is unauthorized and counts the failed attempt' do
        expect { log_in }.to change { account.reload.failed_attempts }.by(1)
        expect(response).to have_http_status(:unauthorized)
      end
    end

    context 'with an unknown username' do
      let(:params) { { type: 'username', username: 'nobody', password: 'secret123' } }

      it 'is unauthorized' do
        log_in

        expect(response).to have_http_status(:unauthorized)
      end
    end

    context 'when the account is pending' do
      let(:account) { create(:user_account, username: 'ana', password: 'secret123', status: :pending) }
      let(:params) { { type: 'username', username: 'ana', password: 'secret123' } }

      it 'is rejected' do
        log_in

        expect(response).to have_http_status(:unprocessable_entity)
        expect(errors.first['detail']).to eq('your account is pending to active')
      end
    end

    context 'when type is phone and the phone is missing' do
      let(:params) { { type: 'phone', password: 'secret123' } }

      it 'asks for the phone' do
        log_in

        expect(response).to have_http_status(:unprocessable_entity)
        expect(errors).to include(a_hash_including('field' => 'phone'))
      end
    end

    context 'when the password is missing' do
      let(:params) { { type: 'username', username: 'ana' } }

      it 'asks for the password' do
        log_in

        expect(response).to have_http_status(:unprocessable_entity)
        expect(errors).to include(a_hash_including('field' => 'password'))
      end
    end
  end

  describe 'DELETE /api/v1/users/session' do
    include ApiDoc::V1::Users::Session::Destroy

    let(:refresh_token) do
      payload = { account_id: account.id, app: 'dengue_chat_plus', verify_aud: true }
      JWTSessions::Session.new(payload:, refresh_payload: payload).login[:refresh]
    end

    it 'flushes the session' do
      delete '/api/v1/users/session', headers: { 'X-Refresh-Token' => refresh_token }

      expect(response).to have_http_status(:no_content)
    end

    it 'rejects an invalid refresh token' do
      delete '/api/v1/users/session', headers: { 'X-Refresh-Token' => 'wrong' }

      expect(response).to have_http_status(:unauthorized)
    end
  end
end
