# frozen_string_literal: true

require 'spec_helper'

RSpec.describe 'GET /api/v1/house_blocks/:id/risk' do
  let(:sector) { fixture_sector(fixture_city) }
  let(:team) { fixture_team(sector:) }
  let(:assigned) { fixture_member(team, first_name: 'Ana') }
  let(:teammate) { fixture_member(team, first_name: 'Bea') }
  let(:outsider) { fixture_member(fixture_team(sector:, name: 'Otra'), first_name: 'Luis') }
  let(:history) do
    {
      changed_to_red: [%w[2026-09-01 green], %w[2026-10-10 red]],
      changed_twice: [%w[2026-09-01 red], %w[2026-10-05 yellow], %w[2026-10-20 green]],
      changed_before_period: [%w[2026-08-01 red], %w[2026-09-15 yellow], %w[2026-10-12 yellow]],
      first_seen_in_period: [%w[2026-10-03 green], %w[2026-10-25 yellow]],
      changed_after_period: [%w[2026-09-01 red], %w[2026-11-05 green]]
    }
  end
  let(:block) do
    houses = history.values.map do |rows|
      fixture_house(wedge: team.wedge, sector:).tap do |house|
        rows.each { |date, status| fixture_house_status(house, date: Date.parse(date), status:) }
      end
    end
    fixture_block('Manzana 1', houses:, members: [assigned])
  end

  before do
    outside_block = fixture_house(wedge: team.wedge, sector:)
    fixture_house_status(outside_block, date: Date.new(2026, 9, 1), status: 'red')
    fixture_house_status(outside_block, date: Date.new(2026, 10, 10), status: 'green')
  end

  def risk(as:, **params)
    get "/api/v1/house_blocks/#{block.id}/risk", params: { from: '2026-10-01', to: '2026-10-31' }.merge(params),
                                                 headers: auth_headers_for(as)
  end

  it 'counts colors at both ends and each house once by its last change in the period' do
    risk(as: assigned)

    expect(response).to have_http_status(:ok)
    expect(response.parsed_body.dig('data', 'type')).to eq('houseBlockRisk')
    expect(response.parsed_body.dig('data', 'attributes')).to eq(
      'start' => { 'green' => 1, 'yellow' => 1, 'red' => 2 },
      'end' => { 'green' => 1, 'yellow' => 2, 'red' => 2 },
      'transitions' => [
        { 'from' => 'red', 'to' => 'green', 'count' => 0 },
        { 'from' => 'yellow', 'to' => 'green', 'count' => 1 },
        { 'from' => 'red', 'to' => 'yellow', 'count' => 0 },
        { 'from' => 'green', 'to' => 'yellow', 'count' => 1 },
        { 'from' => 'green', 'to' => 'red', 'count' => 1 },
        { 'from' => 'yellow', 'to' => 'red', 'count' => 0 }
      ]
    )
  end

  it 'lets a teammate of an assigned brigadista read the block' do
    risk(as: teammate)

    expect(response).to have_http_status(:ok)
  end

  it 'rejects a brigadista from a team with no one assigned to the block' do
    risk(as: outsider)

    expect(response).to have_http_status(:unauthorized)
  end

  it 'lets an admin read any block' do
    risk(as: fixture_member(fixture_team(sector:, name: 'Admins'), first_name: 'Admin', role: 'admin'))

    expect(response).to have_http_status(:ok)
  end
end
