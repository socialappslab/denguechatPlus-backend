# frozen_string_literal: true

RSpec.describe UserAccount do
  describe 'credential normalization on save' do
    it 'stores the username and password lowercased and without spaces' do
      account = create(:user_account, username: 'Ana Maria', password: 'Pass Word1')

      expect(account.reload.username).to eq('anamaria')
      expect(account.authenticate('password1')).to eq(account)
    end

    it 'strips spaces from the phone' do
      expect(create(:user_account, phone: '+51 999 888 777').reload.phone).to eq('+51999888777')
    end
  end

  describe '#normalized_phone' do
    it 'prefixes a missing plus sign' do
      expect(build(:user_account, phone: '51999888777').normalized_phone).to eq('+51999888777')
    end

    it 'returns an empty string without a phone' do
      expect(build(:user_account, phone: nil).normalized_phone).to eq('')
    end
  end

  describe '#role' do
    it 'returns the highest ranked role' do
      account = create(:user_account)
      account.roles << Role.create!(name: Constants::Role::BRIGADIST) << Role.create!(name: Constants::Role::ADMIN)

      expect(account.role.name).to eq(Constants::Role::ADMIN)
    end
  end

  it 'hides discarded accounts from the default scope' do
    account = create(:user_account)
    account.discard

    expect(described_class.find_by(id: account.id)).to be_nil
  end
end
