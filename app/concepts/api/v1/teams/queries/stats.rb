# frozen_string_literal: true

module Api
  module V1
    module Teams
      module Queries
        class Stats
          StatsResult = Struct.new(
            :id,
            :houses_visited,
            :houses_worked,
            :containers_registered,
            :positive_containers,
            :wedge_total_houses,
            keyword_init: true
          )

          def self.call(...)
            new(...).call
          end

          def initialize(team, from:, to:)
            @team = team
            @from = from
            @to = to || Date.current
          end

          def call
            metrics = Api::V1::Rewards::Queries::MetricValues
            inspections = Inspection.where(visit_id: visits.select(:id))

            StatsResult.new(
              id: @team.id,
              houses_visited: metrics.house_days(visits),
              houses_worked: metrics.house_days(metrics.worked_visits(visits)),
              containers_registered: inspections.count,
              positive_containers: metrics.positive_inspections(inspections).count,
              wedge_total_houses: House.where(wedge_id: @team.wedge_id, discarded_at: nil).count
            )
          end

          private

          def visits
            scope = Visit.where(team_id: @team.id)
            scope = scope.where(visited_at: @from.beginning_of_day..) if @from
            scope.where(visited_at: ..@to.end_of_day)
          end
        end
      end
    end
  end
end
