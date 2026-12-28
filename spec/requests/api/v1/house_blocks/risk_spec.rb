# frozen_string_literal: true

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

  describe 'the periods the app offers' do
    let(:history) do
      {
        changed_on_period_start: [%w[2025-05-01 yellow], %w[2026-06-24 green]],
        back_to_start_color: [%w[2025-06-01 green], %w[2026-08-01 yellow], %w[2026-10-01 green]],
        back_to_start_color_recently: [%w[2025-06-01 red], %w[2026-12-01 yellow], %w[2026-12-20 red]],
        changed_today: [%w[2025-06-01 green], %w[2026-12-24 red]],
        duplicate_rows_today: [%w[2025-06-01 green], %w[2026-12-24 yellow], %w[2026-12-24 green]],
        blank_status_row: [%w[2025-06-01 red], ['2026-07-01', nil], %w[2026-11-30 yellow]]
      }
    end

    before do
      discarded = fixture_house(wedge: team.wedge, sector:, discarded_at: Time.current)
      fixture_house_status(discarded, date: Date.new(2025, 6, 1), status: 'green')
      fixture_house_status(discarded, date: Date.new(2026, 12, 1), status: 'red')
      HouseBlockHouse.create!(house_block: block, house: discarded)
    end

    # Late on the 24th in Lima is already the 25th in UTC; the app sends dates from the phone's clock.
    around { |example| travel_to(Time.find_zone!('America/Lima').local(2026, 12, 24, 22), &example) }

    def self.counts(green, yellow, red) = { 'green' => green, 'yellow' => yellow, 'red' => red }

    def transitions(changes)
      described = Api::V1::HouseBlocks::Queries::Risk::TRANSITIONS
      described.map { |from, to| { 'from' => from, 'to' => to, 'count' => changes.fetch("#{from}-#{to}", 0) } }
    end

    {
      'Hoy' => ['2026-12-24', counts(4, 1, 1), counts(3, 1, 2), { 'green-red' => 1 }],
      '30 días' => ['2026-11-24', counts(4, 0, 2), counts(3, 1, 2), { 'red-yellow' => 1, 'green-red' => 1 }],
      '6 meses' => ['2026-06-24', counts(3, 1, 2), counts(3, 1, 2),
                    { 'yellow-green' => 1, 'red-yellow' => 1, 'green-red' => 1 }],
      '1 año' => ['2025-12-24', counts(3, 1, 2), counts(3, 1, 2),
                  { 'yellow-green' => 1, 'red-yellow' => 1, 'green-red' => 1 }]
    }.each do |period, (from, start_counts, end_counts, changes)|
      it "counts only houses that end #{period} in another color than they started it" do
        risk(as: assigned, from:, to: '2026-12-24')

        expect(response.parsed_body.dig('data', 'attributes')).to eq(
          'start' => start_counts, 'end' => end_counts, 'transitions' => transitions(changes)
        )
      end
    end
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
