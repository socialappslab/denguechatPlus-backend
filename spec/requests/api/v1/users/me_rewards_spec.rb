# frozen_string_literal: true

require 'spec_helper'

RSpec.describe 'GET /api/v1/users/me rewards' do
  let(:team) { fixture_team(sector: fixture_sector(fixture_city)) }
  let(:account) { fixture_member(team) }
  let(:skin) { RewardType.create!(code: 'skin', metric: 'worked_houses', name_es: 'Premios', name_en: 'Prizes') }
  let!(:earned_level) do
    skin.reward_levels.create!(code: 'skin-1', threshold: 1, position: 1, name_es: 'Uno', name_en: 'One',
                               description_en: 'First', color_primary: '#111', ring_gradient: '#a, #b')
  end
  let!(:next_level) { skin.reward_levels.create!(code: 'skin-5', threshold: 5, position: 2, name_es: 'Cinco') }

  it 'keeps every level field and the earned rule' do
    fixture_visit(account:, house: fixture_house(wedge: team.wedge, sector: team.sector), visited_at: 1.day.ago)
    reward = UserReward.create!(earner: account, reward_level: earned_level, earned_at: Time.current,
                                count_at_earn: 1, notifiable: true)

    get '/api/v1/users/me', params: { language: 'en' }, headers: auth_headers_for(account)

    track = response.parsed_body.dig('data', 'attributes', 'rewards').first
    expect(track).to include('code' => 'skin', 'name' => 'Prizes', 'currentValue' => 1,
                             'nextLevel' => { 'id' => next_level.id, 'code' => 'skin-5', 'name' => 'Cinco',
                                              'threshold' => 5, 'remaining' => 4 })
    expect(track['levels'].first).to eq(
      'id' => earned_level.id, 'code' => 'skin-1', 'name' => 'One', 'description' => 'First', 'threshold' => 1,
      'position' => 1, 'earned' => true, 'earnedAt' => reward.earned_at.as_json, 'new' => true,
      'userRewardId' => reward.id, 'imageUrl' => nil, 'lockedImageUrl' => nil, 'colorPrimary' => '#111',
      'colorSecondary' => nil, 'colorBackground' => nil, 'ringGradient' => %w[#a #b]
    )
    expect(track['levels'].last).to include('earned' => false, 'userRewardId' => nil)
  end
end
