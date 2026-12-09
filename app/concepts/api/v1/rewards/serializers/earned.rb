# frozen_string_literal: true

module Api
  module V1
    module Rewards
      module Serializers
        # Metric values and earned levels for many brigadistas at once, keyed by user account id.
        # Query count does not depend on how many accounts are passed.
        class Earned
          def self.call(...)
            new(...).call
          end

          def initialize(user_account_ids, language: 'es')
            @user_account_ids = user_account_ids
            @language = language
          end

          def call
            values = Api::V1::Rewards::Queries::MetricValues.for_user_accounts(user_account_ids)
            user_rewards = UserReward.where(earner_type: UserAccount.name, earner_id: user_account_ids)
                                     .group_by(&:earner_id)

            user_account_ids.index_with do |id|
              member_values = values.fetch(id)
              rewards_by_level = user_rewards.fetch(id, []).index_by(&:reward_level_id)

              {
                workedHouses: member_values['worked_houses'],
                positiveContainers: member_values['positive_containers'],
                rewards: reward_types.map { |type| track(type, member_values.fetch(type.metric, 0), rewards_by_level) }
              }
            end
          end

          private

          attr_reader :user_account_ids, :language

          def track(reward_type, current_value, rewards_by_level)
            earned = levels_by_type.fetch(reward_type.id, []).select do |level|
              level.earned?(current_value, rewards_by_level[level.id])
            end

            {
              code: reward_type.code,
              metric: reward_type.metric,
              earnedCount: earned.size,
              earned: earned.map { |level| presented_levels.fetch(level.id) }
            }
          end

          def reward_types
            @reward_types ||= RewardType.usable.to_a
          end

          def levels_by_type
            @levels_by_type ||= RewardLevel.usable.reorder(:threshold, :id).with_attached_image
                                           .group_by(&:reward_type_id)
          end

          def presented_levels
            @presented_levels ||= levels_by_type.values.flatten.to_h do |level|
              [level.id, Level.call(level, language:)]
            end
          end
        end
      end
    end
  end
end
