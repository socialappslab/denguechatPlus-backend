# frozen_string_literal: true

module Api
  module V1
    module HouseBlocks
      module Queries
        # Risk colors of the block's current houses at the start and end of a period, and how they moved.
        class Risk
          COLORS = %w[green yellow red].freeze
          # [previous, new] status pairs, in the order the client lists them.
          TRANSITIONS = [
            %w[red green],
            %w[yellow green],
            %w[red yellow],
            %w[green yellow],
            %w[green red],
            %w[yellow red]
          ].freeze

          RiskResult = Struct.new(:id, :start_counts, :end_counts, :transitions, keyword_init: true)

          def self.call(...)
            new(...).call
          end

          def initialize(house_block_id, from:, to:)
            @house_block_id = house_block_id
            @from = from || 6.months.ago.to_date
            @to = to || Date.current
          end

          def call
            counts = transition_counts

            RiskResult.new(
              id: @house_block_id,
              start_counts: latest_status_counts(nil...@from),
              end_counts: latest_status_counts(nil..@to),
              transitions: TRANSITIONS.map { |from, to| { from:, to:, count: counts.fetch([from, to], 0) } }
            )
          end

          private

          # Rows without a color carry no risk, so they neither count nor break a house's chain of colors.
          def statuses
            house_ids = HouseBlockHouse.joins(:house)
                                       .where(house_block_id: @house_block_id, houses: { discarded_at: nil })
                                       .select(:house_id)
            HouseStatus.where(house_id: house_ids, status: COLORS)
          end

          def latest_statuses(dates)
            statuses.where(date: dates)
                    .select('DISTINCT ON (house_id) house_id, status')
                    .order(:house_id, date: :desc, id: :desc)
          end

          def latest_status_counts(dates)
            counts = HouseStatus.from(latest_statuses(dates), :latest).group('latest.status').count

            COLORS.index_with { |color| counts.fetch(color, 0) }
          end

          # Each house counts once, by its last change inside the period; the row it changed from may be older.
          # A house that ends the period in the color it started it did not change, however often it moved.
          def transition_counts
            HouseStatus.from(last_changes, :changes)
                       .joins("LEFT JOIN (#{latest_statuses(nil...@from).to_sql}) period_start " \
                              'ON period_start.house_id = changes.house_id')
                       .where('period_start.status IS DISTINCT FROM changes.status')
                       .group('changes.previous_status', 'changes.status')
                       .count
          end

          def last_changes
            ordered = statuses.where(date: ..@to).select(
              'house_id, date, id, status',
              'LAG(status) OVER (PARTITION BY house_id ORDER BY date, id) AS previous_status'
            )
            HouseStatus.from(ordered, :house_statuses)
                       .where(date: @from..)
                       .where('previous_status <> status')
                       .select('DISTINCT ON (house_id) house_id, previous_status, status')
                       .order(:house_id, date: :desc, id: :desc)
          end
        end
      end
    end
  end
end
