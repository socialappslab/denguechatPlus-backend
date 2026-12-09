# frozen_string_literal: true

module Api
  module V1
    module Wedges
      module Queries
        class Stats
          StatsResult = Struct.new(
            :id,
            :houses_visited,
            :houses_worked,
            :positive_containers,
            :coverage_percentage,
            :houses_with_aedes_percentage,
            :houses_with_aedes_count,
            :house_access_status,
            :house_access_status_chart,
            :container_positives,
            :container_positives_chart,
            :container_types_inspected,
            :container_types_inspected_chart,
            :risk_change,
            :house_color_distribution,
            keyword_init: true
          )

          SECTIONS = {
            house_access_status: HouseAccessStatus,
            house_access_status_chart: HouseAccessStatusChart,
            container_positives: ContainerPositives,
            container_positives_chart: ContainerPositivesChart,
            container_types_inspected: ContainerTypesInspected,
            container_types_inspected_chart: ContainerTypesInspectedChart,
            risk_change: RiskChange,
            house_color_distribution: HouseColorDistribution
          }.freeze

          def initialize(wedge_id, from:, to:)
            @wedge_id = wedge_id
            @from = from
            @to = to || Date.current
          end

          def self.call(...)
            new(...).call
          end

          def call
            StatsResult.new(
              id: @wedge_id,
              houses_visited:,
              houses_worked: Rewards::Queries::MetricValues.house_days(
                Rewards::Queries::MetricValues.worked_visits(visit_scope)
              ),
              positive_containers:,
              coverage_percentage:,
              houses_with_aedes_percentage:,
              houses_with_aedes_count: aedes_houses.last,
              **SECTIONS.transform_values { |query| query.call(@wedge_id, from: @from, to: @to) }
            )
          end

          private

          def visit_scope
            Visit.joins(:house).where(houses: { wedge_id: @wedge_id }, visits: { visited_at: time_range })
          end

          def inspection_scope
            Inspection.joins(visit: :house)
                      .where(houses: { wedge_id: @wedge_id }, inspections: { created_at: time_range })
          end

          def house_status_scope
            HouseStatus.where(wedge_id: @wedge_id, date: @from..@to)
          end

          def time_range
            @from&.beginning_of_day..@to.end_of_day
          end

          def houses_visited
            visit_scope.distinct.count(:house_id)
          end

          def positive_containers
            inspection_scope.where(color: %w[yellow red]).count
          end

          def coverage_percentage
            total_houses = houses_visited
            return 0 if total_houses.zero?

            accessible_houses = visit_scope.joins(:visit_permission_option)
                                           .where(options: { value: '1' })
                                           .distinct
                                           .count(:house_id)

            ((accessible_houses.to_f / total_houses) * 100).round(2)
          end

          def aedes_houses
            @aedes_houses ||= house_status_scope.pick(
              Arel.sql('COUNT(DISTINCT house_id)'),
              Arel.sql("COUNT(DISTINCT house_id) FILTER (WHERE status = 'red')")
            )
          end

          def houses_with_aedes_percentage
            total_houses, red_houses = aedes_houses
            return 0 if total_houses.zero?

            ((red_houses.to_f / total_houses) * 100).round(2)
          end
        end
      end
    end
  end
end
