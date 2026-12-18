# frozen_string_literal: true

RSpec.describe 'GET /api/v1/wedges/:id/stats' do
  let(:sector) { fixture_sector(fixture_city) }
  let(:team) { fixture_team(sector:) }
  let(:admin) { fixture_member(team, role: 'admin') }

  before do
    admin.roles.first.permissions << Permission.find_or_create_by!(name: 'stats', resource: 'wedges')
    h1, h2, h3 = Array.new(3) { fixture_house(wedge: team.wedge, sector:) }
    fixture_house_status(h1, date: Date.new(2026, 10, 5), status: 'red')
    fixture_house_status(h1, date: Date.new(2026, 10, 20), status: 'green')
    fixture_house_status(h2, date: Date.new(2026, 10, 7), status: 'yellow')
    fixture_house_status(h3, date: Date.new(2026, 9, 1), status: 'red')
    account = admin
    fixture_visit(account:, house: h1, visited_at: Time.zone.local(2026, 10, 5, 10))
    fixture_visit(account:, house: h1, visited_at: Time.zone.local(2026, 10, 20, 10))
    fixture_visit(account:, house: h2, visited_at: Time.zone.local(2026, 10, 7, 10), permission: '2')
  end

  it 'counts worked house-days with permission next to visited houses' do
    get "/api/v1/wedges/#{team.wedge_id}/stats", params: { from: '2026-10-01', to: '2026-10-31' },
                                                 headers: auth_headers_for(admin)

    expect(response.parsed_body.dig('data', 'attributes')).to include('housesWorked' => 2, 'housesVisited' => 2)
  end

  it 'counts all history even when rewards count from a start date' do
    RewardType.create!(code: 'skin', metric: 'worked_houses', starts_at: Time.current)

    get "/api/v1/wedges/#{team.wedge_id}/stats", params: { from: '2026-10-01', to: '2026-10-31' },
                                                 headers: auth_headers_for(admin)

    expect(response.parsed_body.dig('data', 'attributes')).to include('housesWorked' => 2)
  end

  it 'reports the number of houses with aedes next to their percentage' do
    get "/api/v1/wedges/#{team.wedge_id}/stats", params: { from: '2026-10-01', to: '2026-10-31' },
                                                 headers: auth_headers_for(admin)

    expect(response).to have_http_status(:ok)
    attributes = response.parsed_body.dig('data', 'attributes')
    expect(attributes).to include('housesWithAedesCount' => 1, 'housesWithAedesPercentage' => 50.0)
    expect(attributes.keys).to contain_exactly(
      'housesVisited', 'housesWorked', 'positiveContainers', 'coveragePercentage', 'housesWithAedesPercentage',
      'housesWithAedesCount', 'houseAccessStatus', 'houseAccessStatusChart', 'containerPositives',
      'containerPositivesChart', 'containerTypesInspected', 'containerTypesInspectedChart', 'riskChange',
      'houseColorDistribution'
    )
    expect(attributes['riskChange'].first).to include('period' => 'Oct', 'green' => 1, 'yellow' => 1, 'red' => 1)
  end
end
