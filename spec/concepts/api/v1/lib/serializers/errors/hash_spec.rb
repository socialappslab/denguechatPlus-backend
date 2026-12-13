# frozen_string_literal: true

RSpec.describe Api::V1::Lib::Serializers::Errors::Hash do
  subject(:serialized) { described_class.new(errors).serializable_hash }

  context 'with a custom error' do
    let(:errors) do
      ErrorFormater.new_error(field: :base, msg: 'Wrong credentials', custom_predicate: :credentials_wrong?)
    end

    it 'maps the custom predicate to its error code' do
      expect(serialized).to eq(
        errors: [{ error_code: Constants::ErrorCodes::CODE[:credentials_wrong?], detail: 'Wrong credentials',
                   field: :base }]
      )
    end
  end

  context 'with dry-validation errors' do
    let(:contract) do
      Class.new(Dry::Validation::Contract) do
        params { required(:name).filled(:string) }
      end
    end
    let(:errors) { contract.new.call({}).errors }

    it 'renders one entry per failing key' do
      expect(serialized[:errors]).to contain_exactly(
        a_hash_including(detail: 'is missing', field: :name)
      )
    end
  end
end
