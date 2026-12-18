# frozen_string_literal: true

require 'rake'

RSpec.describe 'data_migration:reset_user_rewards' do # rubocop:disable RSpec/DescribeClass
  let(:task) { Rake::Task['data_migration:reset_user_rewards'] }
  let(:team) { fixture_team(sector: fixture_sector(fixture_city)) }
  let(:account) { fixture_member(team) }
  let(:profile) { account.user_profile }
  let(:start) { 1.day.from_now.change(usec: 0) }

  before do
    Rails.application.load_tasks unless Rake::Task.task_defined?('data_migration:reset_user_rewards')
    load Rails.root.join('db/seeds/rewards.rb')
  end

  def level(code)
    RewardLevel.find_by!(code:)
  end

  def award(account, code, earned_at: 1.week.ago)
    UserReward.create!(earner: account, reward_level: level(code), earned_at:, count_at_earn: 1)
  end

  def invoke(starts_at)
    task.reenable
    ENV['STARTS_AT'] = starts_at
    task.invoke
  ensure
    ENV.delete('STARTS_AT')
  end

  def reset
    expect { invoke(start.iso8601) }.to output.to_stdout
  end

  it 'zeroes every brigadista from the start date with the new thresholds' do
    house = fixture_house(wedge: team.wedge, sector: team.sector)
    fixture_inspection(fixture_visit(account:, house:, visited_at: 1.day.ago), color: 'red')
    award(account, 'star-detective')
    award(account, 'skin-polo')
    profile.update!(equipped_reward_level: level('skin-polo'), skin_manually_chosen: true)

    reset

    expect(RewardType.distinct.pluck(:starts_at)).to eq([start])
    expect(UserReward.count).to eq(0)
    expect(profile.reload).to have_attributes(equipped_reward_level_id: nil, skin_manually_chosen: false)
    expect(Api::V1::Rewards::Queries::MetricValues.call(account))
      .to eq('worked_houses' => 0, 'positive_containers' => 0)
    expect(RewardLevel.order(:id).pluck(:code, :threshold)).to contain_exactly(
      ['skin-polo', 30], ['skin-lupa', 60], ['skin-capa', 90], ['star-detective', 1], ['star-sargento', 2],
      ['star-protector', 5], ['star-paladin', 8], ['star-campeon', 12]
    )
  end

  it 'keeps awards and pinned skins earned since the start when rerun' do
    reset
    earned = award(account, 'skin-polo', earned_at: start + 1.hour)
    profile.update!(equipped_reward_level: level('skin-polo'), skin_manually_chosen: true)

    travel_to(start + 2.hours) { reset }

    expect(earned.reload).to be_persisted
    expect(profile.reload).to have_attributes(equipped_reward_level_id: level('skin-polo').id,
                                              skin_manually_chosen: true)
  end

  it 'deletes awards earned after a past start date that counted all history' do
    award(account, 'star-detective', earned_at: 1.hour.ago)

    expect { invoke(1.day.ago.iso8601) }.to output.to_stdout

    expect(UserReward.count).to eq(0)
  end
end
