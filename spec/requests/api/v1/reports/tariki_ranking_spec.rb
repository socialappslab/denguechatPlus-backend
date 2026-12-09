# frozen_string_literal: true

require 'spec_helper'

RSpec.describe 'GET /api/v1/reports/tariki_ranking' do
  let(:city) { fixture_city }
  let(:sector) { fixture_sector(city, name: 'Sector Norte') }
  let(:viewer) { fixture_member(fixture_team(sector:, name: 'Delta'), first_name: 'Zoe') }
  let(:wedge) { Wedge.create!(name: 'Cuña casas') }

  def team_with_blocks(name, blocks, sector: self.sector)
    team = fixture_team(sector:, name:, wedge: Wedge.create!(name: "Cuña #{name}"))
    member = fixture_member(team, first_name: name)
    blocks.each { |block_name, houses| fixture_block(block_name, houses:, members: [member]) }
    team
  end

  def houses(tariki:, other: 0)
    Array.new(tariki) { fixture_house(wedge:, sector:, tariki_status: true) } +
      Array.new(other) { fixture_house(wedge:, sector:) }
  end

  before do
    shared = houses(tariki: 1)
    team_with_blocks('Beta', { 'B1' => houses(tariki: 3) })
    team_with_blocks('Alfa', { 'A2' => houses(tariki: 2, other: 1) + shared, 'A1' => shared })
    discarded_house = fixture_house(wedge:, sector:, tariki_status: true, discarded_at: Time.current)
    gamma = team_with_blocks('Gamma', { 'G1' => houses(tariki: 1, other: 1) + [discarded_house] })
    fixture_block('G-old', houses: houses(tariki: 4), members: gamma.members.map(&:user_account))
      .update!(discarded_at: Time.current)
    fixture_block('D1', houses: houses(tariki: 0, other: 1), members: [viewer])
    team_with_blocks('Epsilon', { 'E1' => houses(tariki: 5) }).discard
    team_with_blocks('Lejos', { 'L1' => houses(tariki: 9) }, sector: fixture_sector(fixture_city('Lima')))
  end

  def ranking(**params)
    get '/api/v1/reports/tariki_ranking', params:, headers: auth_headers_for(viewer)
    response.parsed_body
  end

  it 'ranks the city teams by tariki houses, then name, and appends the viewer team outside the top' do
    body = ranking(limit: 2)

    expect(response).to have_http_status(:ok)
    expect(body.map { |row| row.slice('position', 'name', 'tarikiHouses', 'totalHouses', 'mine') }).to eq(
      [
        { 'position' => 1, 'name' => 'Alfa', 'tarikiHouses' => 3, 'totalHouses' => 4, 'mine' => false },
        { 'position' => 2, 'name' => 'Beta', 'tarikiHouses' => 3, 'totalHouses' => 3, 'mine' => false },
        { 'position' => 4, 'name' => 'Delta', 'tarikiHouses' => 0, 'totalHouses' => 1, 'mine' => true }
      ]
    )
    expect(body.first).to include('sectorName' => 'Sector Norte', 'wedgeName' => 'Cuña Alfa',
                                  'houseBlockNames' => %w[A1 A2])
  end

  it 'lists the viewer team once when it is already in the top' do
    body = ranking

    expect(body.map { |row| [row['position'], row['name']] })
      .to eq([[1, 'Alfa'], [2, 'Beta'], [3, 'Gamma'], [4, 'Delta']])
    expect(body.find { |row| row['name'] == 'Gamma' }).to include('tarikiHouses' => 1, 'totalHouses' => 2)
  end

  it 'rejects a non-positive limit' do
    ranking(limit: 0)

    expect(response).to have_http_status(:unprocessable_entity)
  end
end
