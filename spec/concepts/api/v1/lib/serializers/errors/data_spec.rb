# frozen_string_literal: true

RSpec.describe Api::V1::Lib::Serializers::Errors::Data do
  it 'renders the error code, message and field' do
    data = described_class.new(:username, 'is taken', nil, nil, 7).data

    expect(data).to eq(error_code: 7, detail: 'is taken', field: :username)
  end
end
