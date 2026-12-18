# frozen_string_literal: true

module Api
  module V1
    module Rewards
      module Queries
        # Current value of every reward metric for brigadistas, keyed by RewardType::METRICS.
        # A metric counts only visits from its reward type's starts_at, when set.
        # The class-level helpers define what a worked house and a positive container are,
        # so team stats count them the same way rewards do; they never apply starts_at.
        class MetricValues
          def self.call(user_account)
            for_user_accounts([user_account.id]).fetch(user_account.id)
          end

          def self.for_user_accounts(user_account_ids)
            visits = counted_visits(user_account_ids)
            worked = house_days(worked_visits(visits.fetch('worked_houses')).group(:user_account_id))
            positives = positive_inspections(Inspection.joins(:visit).merge(visits.fetch('positive_containers')))
                        .group('visits.user_account_id')
                        .count

            user_account_ids.index_with do |id|
              { 'worked_houses' => worked.fetch(id, 0), 'positive_containers' => positives.fetch(id, 0) }
            end
          end

          def self.counted_visits(user_account_ids)
            starts_at = RewardType.kept.where.not(starts_at: nil).group(:metric).maximum(:starts_at)
            visits = Visit.where(user_account_id: user_account_ids)

            RewardType::METRICS.index_with do |metric|
              starts_at[metric] ? visits.where(visited_at: starts_at[metric]..) : visits
            end
          end
          private_class_method :counted_visits

          def self.worked_visits(visits)
            visits.joins(:visit_permission_option).where(options: { value: '1' })
          end

          # Counted once per house per local day; returns a Hash when the relation is grouped.
          def self.house_days(visits)
            local_day = "(visits.visited_at AT TIME ZONE 'UTC' AT TIME ZONE '#{Time.zone.tzinfo.name}')::date"

            visits.where.not(visited_at: nil)
                  .distinct
                  .count(Arel.sql("(visits.house_id, #{local_day})"))
          end

          def self.positive_inspections(inspections)
            inspections.where(color: Constants::RiskColor::RED)
          end
        end
      end
    end
  end
end
