# frozen_string_literal: true

require 'spec_helper'

RSpec.describe 'GET /api/v1/teams/:id' do
  let(:city) { fixture_city }
  let(:sector) { fixture_sector(city) }
  let(:team) { fixture_team(sector:) }
  let(:viewer) { fixture_member(team, first_name: 'Zoe') }
  let(:skin) { RewardType.create!(code: 'skin', metric: 'worked_houses', name_es: 'Premios', position: 1) }
  let(:star) { RewardType.create!(code: 'star', metric: 'positive_containers', name_es: 'Medallas', position: 2) }
  let!(:skin_levels) do
    # Positions run against thresholds so the spec shows earned levels follow threshold order.
    [[1, 3], [3, 2], [10, 1]].map do |threshold, position|
      skin.reward_levels.create!(code: "skin-#{threshold}", threshold:, position:,
                                 name_es: "Nivel #{threshold}", name_en: "Level #{threshold}",
                                 color_primary: '#111', ring_gradient: '#a, #b')
    end
  end
  let!(:star_levels) do
    [1, 5].map { |threshold| star.reward_levels.create!(code: "star-#{threshold}", threshold:, name_es: 'Estrella') }
  end

  def visit_houses(account, days:, positives: 0)
    house = fixture_house(wedge: team.wedge, sector:)
    visits = Array.new(days) { |day| fixture_visit(account:, house:, visited_at: (day + 1).days.ago) }
    positives.times { fixture_inspection(visits.first, color: 'red') }
    visits
  end

  def show_team(id = team.id, **params)
    get "/api/v1/teams/#{id}", params:, headers: auth_headers_for(viewer)
  end

  def member_json(account)
    response.parsed_body.dig('data', 'attributes', 'members').find { |item| item['userAccountId'] == account.id }
  end

  it 'adds all-time metrics and earned levels per reward track to each member' do
    worker = fixture_member(team, first_name: 'Ana')
    fixture_inspection(visit_houses(worker, days: 3, positives: 1).first, color: 'yellow')
    fixture_visit(account: worker, house: fixture_house(wedge: team.wedge, sector:), visited_at: 1.day.ago,
                  permission: '0')
    skin.reward_levels.create!(code: 'skin-retired', threshold: 2, active: false)

    show_team(language: 'en')

    expect(response).to have_http_status(:ok)
    expect(member_json(worker)).to include(
      'workedHouses' => 3,
      'positiveContainers' => 1,
      'rewards' => [
        { 'code' => 'skin', 'metric' => 'worked_houses', 'earnedCount' => 2,
          'earned' => skin_levels.first(2).map { |level| level_json(level, name: "Level #{level.threshold}") } },
        { 'code' => 'star', 'metric' => 'positive_containers', 'earnedCount' => 1,
          'earned' => [level_json(star_levels[0], name: 'Estrella')] }
      ]
    )
  end

  it 'counts a level as earned when its reward row exists even below the threshold' do
    UserReward.create!(earner: viewer, reward_level: skin_levels[2], earned_at: Time.current, count_at_earn: 10)

    show_team

    skin_track = member_json(viewer)['rewards'].find { |track| track['code'] == 'skin' }
    expect(skin_track).to include('earnedCount' => 1,
                                  'earned' => [level_json(skin_levels[2], name: 'Nivel 10')])
    expect(member_json(viewer)['workedHouses']).to eq(0)
  end

  it 'runs the same number of queries for 2 members as for 6' do
    small = fixture_team(sector:, name: 'Brigada chica')
    big = fixture_team(sector:, name: 'Brigada grande')
    [[small, 2], [big, 6]].each do |brigade, size|
      Array.new(size) { |index| fixture_member(brigade, first_name: "M#{index}") }.each do |account|
        visit_houses(account, days: 2, positives: 1)
        UserReward.create!(earner: account, reward_level: skin_levels[0], earned_at: Time.current, count_at_earn: 1)
      end
    end
    show_team(small.id)

    small_count = count_queries { show_team(small.id) }
    big_count = count_queries { show_team(big.id) }

    expect(response.parsed_body.dig('data', 'attributes', 'members').size).to eq(6)
    expect(big_count).to eq(small_count)
  end

  def level_json(level, name:)
    {
      'id' => level.id, 'code' => level.code, 'name' => name, 'threshold' => level.threshold,
      'position' => level.position, 'imageUrl' => nil, 'colorPrimary' => level.color_primary,
      'colorSecondary' => nil, 'colorBackground' => nil, 'ringGradient' => level.ring_gradient.to_s.split(', ')
    }
  end

  def count_queries(&)
    count = 0
    counter = ->(*, payload) { count += 1 unless payload[:name] == 'SCHEMA' || payload[:cached] }
    ActiveSupport::Notifications.subscribed(counter, 'sql.active_record', &)
    count
  end
end
