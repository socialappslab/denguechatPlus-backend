# frozen_string_literal: true

RSpec.describe 'ApiDoc::V1::Users::Account::Api', :dox do
  include ApiDoc::V1::Users::Account::Api

  describe 'POST /api/v1/users/accounts' do
    include ApiDoc::V1::Users::Account::Create

    subject(:sign_up) { post '/api/v1/users/accounts', params:, as: :json }

    let(:neighborhood) { create(:neighborhood) }
    let(:organization) { create(:organization) }
    let(:credentials) { { username: 'Ana', password: 'secret123' } }
    let(:params) do
      credentials.merge(
        userProfile: {
          firstName: 'Ana', lastName: 'Pérez',
          cityId: neighborhood.city_id, neighborhoodId: neighborhood.id, organizationId: organization.id
        }
      )
    end
    let(:errors) { response.parsed_body['errors'] }

    before { Role.create!(name: Constants::Role::BRIGADIST) }

    it 'creates a pending brigadista account with its profile' do
      expect { sign_up }.to change(UserAccount.unscoped, :count).by(1)

      account = UserAccount.unscoped.last
      expect(response).to have_http_status(:ok)
      expect(account).to have_attributes(username: 'ana', status: 'pending')
      expect(account.roles.pluck(:name)).to eq([Constants::Role::BRIGADIST])
      expect(account.user_profile).to have_attributes(first_name: 'Ana', neighborhood_id: neighborhood.id)
    end

    context 'with only a phone' do
      let(:credentials) { { phone: '+51999888777', password: 'secret123' } }

      it 'creates the account' do
        expect { sign_up }.to change(UserAccount.unscoped, :count).by(1)
        expect(UserAccount.unscoped.last.phone).to eq('+51999888777')
      end
    end

    context 'without username or phone' do
      let(:credentials) { { password: 'secret123' } }

      it 'asks for a credential' do
        sign_up

        expect(response).to have_http_status(:unprocessable_entity)
        expect(errors.pluck('field')).to include('phone', 'username')
      end
    end

    context 'when the username is taken' do
      before { create(:user_account, username: 'ana') }

      it 'is rejected' do
        expect { sign_up }.not_to change(UserAccount.unscoped, :count)
        expect(response).to have_http_status(:unprocessable_entity)
        expect(errors).to include(a_hash_including('field' => 'username'))
      end
    end
  end
end
