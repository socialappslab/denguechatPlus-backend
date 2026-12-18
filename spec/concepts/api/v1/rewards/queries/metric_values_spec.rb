# frozen_string_literal: true

RSpec.describe Api::V1::Rewards::Queries::MetricValues do
  let(:team) { fixture_team(sector: fixture_sector(fixture_city)) }
  let(:account) { fixture_member(team) }
  let(:start) { Time.zone.parse('2027-01-05 00:00') }

  before do
    houses = Array.new(2) { fixture_house(wedge: team.wedge, sector: team.sector) }
    before_start = fixture_visit(account:, house: houses.first, visited_at: start - 1.minute)
    from_start = fixture_visit(account:, house: houses.last, visited_at: start)
    fixture_inspection(before_start, color: 'red')
    fixture_inspection(from_start, color: 'red')
    fixture_inspection(from_start, color: 'red')
  end

  def reward_type(code, metric, starts_at: nil)
    RewardType.create!(code:, metric:, starts_at:)
  end

  it 'counts all history when no reward type has a start date' do
    reward_type('skin', 'worked_houses')

    expect(described_class.call(account)).to eq('worked_houses' => 2, 'positive_containers' => 3)
  end

  it 'counts each metric only from the start date of its reward type' do
    reward_type('skin', 'worked_houses', starts_at: start)
    reward_type('star', 'positive_containers', starts_at: start + 1.day)

    expect(described_class.call(account)).to eq('worked_houses' => 1, 'positive_containers' => 0)
  end

  it 'ignores the start date of a discarded reward type' do
    reward_type('skin', 'worked_houses', starts_at: start).discard

    expect(described_class.call(account)).to eq('worked_houses' => 2, 'positive_containers' => 3)
  end
end
