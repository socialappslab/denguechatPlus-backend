# frozen_string_literal: true

RSpec.describe 'ApiDoc::V1::Organization::Api', :dox do
  include ApiDoc::V1::Organization::Api

  let(:base_path) { '/api/v1' }
  let(:organization1) { create(:organization, name: 'test', discarded_at: nil) }
  let(:organization2) { create(:organization, name: 'organization', discarded_at: nil) }

  let(:current_user) do
    create(:user_profile, :with_account)
  end
  let(:user_account) { current_user.user_account }

  let(:headers) { {} }
  let(:params) {  {} }
  let(:organization_id) { organization1.id }

  describe 'GET /index' do
    include ApiDoc::V1::Organization::Index

    before do
      organization1
      organization2
      get "#{base_path}/organizations", headers: headers, params: params
    end

    describe 'Success' do
      it 'renders organizations' do
        expect(response).to match_json_schema('organizations/index')
        expect(response).to match_resource_type('organization')
        expect(response).to be_ok
      end

      context 'when some filter is present' do
        let(:params) { { filter: { name: 'test' } } }

        it 'renders organizations with name filter' do
          total = response.parsed_body.dig('meta', 'total')
          expect(response).to match_resource_type('organization')
          p response.body
          expect(total).to eq 1
          expect(response).to be_ok
        end
      end
    end
  end
end
