# frozen_string_literal: true

RSpec.describe 'GET /api/v1/teams/:id/stats' do
  let(:city) { fixture_city }
  let(:sector) { fixture_sector(city) }
  let(:team) { fixture_team(sector:) }
  let(:other_team) { fixture_team(sector:, name: 'Otra brigada') }
  let(:member) { fixture_member(team) }
  let(:outsider) { fixture_member(other_team, first_name: 'Luis') }
  let(:houses) { Array.new(3) { fixture_house(wedge: team.wedge, sector:) } }
  let(:lima) { ActiveSupport::TimeZone['America/Lima'] }

  before do
    fixture_house(wedge: team.wedge, sector:, discarded_at: Time.current)
    fixture_house(wedge: other_team.wedge, sector:)

    h1, h2, h3 = houses
    first = fixture_visit(account: member, house: h1, visited_at: lima.parse('2026-10-05 10:00'))
    fixture_visit(account: member, house: h1, visited_at: lima.parse('2026-10-05 15:00'))
    fixture_visit(account: member, house: h1, visited_at: lima.parse('2026-10-06 10:00'))
    refused = fixture_visit(account: member, house: h2, visited_at: lima.parse('2026-10-07 10:00'), permission: '0')
    # 23:30 and 00:30 in Lima fall on the same UTC day but on two local days.
    fixture_visit(account: member, house: h3, visited_at: lima.parse('2026-10-08 23:30'))
    fixture_visit(account: member, house: h3, visited_at: lima.parse('2026-10-09 00:30'))

    before_range = fixture_visit(account: member, house: h1, visited_at: lima.parse('2026-09-15 10:00'))
    fixture_visit(account: member, house: h2, visited_at: lima.parse('2026-10-10 10:00')).discard
    elsewhere = fixture_visit(account: outsider, house: h2, visited_at: lima.parse('2026-10-11 10:00'))

    fixture_inspection(first, color: 'red')
    fixture_inspection(first, color: 'yellow')
    fixture_inspection(refused, color: 'red')
    fixture_inspection(before_range, color: 'red')
    fixture_inspection(elsewhere, color: 'red')
  end

  def stats(as:, **params)
    get "/api/v1/teams/#{team.id}/stats", params: { from: '2026-10-01', to: '2026-11-30' }.merge(params),
                                          headers: auth_headers_for(as)
  end

  it 'counts house-days visited and worked, containers and wedge houses for the team in range' do
    stats(as: member)

    expect(response).to have_http_status(:ok)
    body = response.parsed_body
    expect(body.dig('data', 'type')).to eq('teamStats')
    expect(body.dig('data', 'attributes')).to eq(
      'housesVisited' => 5,
      'housesWorked' => 4,
      'containersRegistered' => 3,
      'positiveContainers' => 2,
      'wedgeTotalHouses' => 3
    )
  end

  it 'counts all history even when rewards count from a start date' do
    RewardType.create!(code: 'skin', metric: 'worked_houses', starts_at: Time.current)
    RewardType.create!(code: 'star', metric: 'positive_containers', starts_at: Time.current)

    stats(as: member)

    expect(response.parsed_body.dig('data', 'attributes')).to include('housesWorked' => 4, 'positiveContainers' => 2)
  end

  it 'lets an admin read any team' do
    stats(as: fixture_member(other_team, first_name: 'Admin', role: 'admin'))

    expect(response).to have_http_status(:ok)
  end

  it 'rejects a brigadista from another team' do
    stats(as: outsider)

    expect(response).to have_http_status(:unauthorized)
  end

  it 'rejects an inverted date range' do
    stats(as: member, from: '2026-12-01')

    expect(response).to have_http_status(:unprocessable_entity)
  end

  it 'returns not found for a discarded team' do
    team.discard
    stats(as: member)

    expect(response).to have_http_status(:not_found)
  end
end
