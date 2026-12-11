# frozen_string_literal: true

module Api
  module V1
    module Reports
      module Queries
        # Teams of the current user's city ranked by tariki houses in the blocks their members are assigned to.
        class TarikiRanking
          RankingRow = Struct.new(:position, :team_id, :name, :sector_name, :wedge_name, :house_block_names,
                                  :tariki_houses, :total_houses, :mine, keyword_init: true)

          # House blocks have no team column; a team covers the blocks assigned to its members.
          TEAM_HOUSES_JOIN = <<~SQL.squish
            LEFT JOIN user_profiles ON user_profiles.team_id = teams.id
            LEFT JOIN user_profile_house_blocks ON user_profile_house_blocks.user_profile_id = user_profiles.id
            LEFT JOIN house_blocks ON house_blocks.id = user_profile_house_blocks.house_block_id
              AND house_blocks.discarded_at IS NULL
            LEFT JOIN house_block_houses ON house_block_houses.house_block_id = house_blocks.id
            LEFT JOIN houses ON houses.id = house_block_houses.house_id AND houses.discarded_at IS NULL
          SQL

          def self.call(...)
            new(...).call
          end

          def initialize(current_user, limit:)
            profile = current_user.user_profile
            team = profile&.team
            @team_id = team&.id
            @city_id = team&.sector&.city_id || profile&.city_id
            @limit = limit
          end

          def call
            rows = ranked_teams.each_with_index.map { |team, index| row(team, index + 1) }
            top = rows.first(@limit)
            mine = rows.find(&:mine)
            return top if mine.nil? || top.include?(mine)

            top + [mine]
          end

          private

          def ranked_teams
            Team.kept
                .joins(:sector)
                .left_joins(:wedge)
                .joins(TEAM_HOUSES_JOIN)
                .where(neighborhoods: { city_id: @city_id })
                .group('teams.id', 'neighborhoods.name', 'wedges.name')
                .select(
                  'teams.id, teams.name, neighborhoods.name AS sector_name, wedges.name AS wedge_name',
                  'COUNT(DISTINCT houses.id) FILTER (WHERE houses.tariki_status) AS tariki_houses',
                  'COUNT(DISTINCT houses.id) AS total_houses',
                  'ARRAY_REMOVE(ARRAY_AGG(DISTINCT house_blocks.name ORDER BY house_blocks.name), NULL) ' \
                  'AS house_block_names'
                )
                .order(Arel.sql('tariki_houses DESC, teams.name, teams.id'))
          end

          def row(team, position)
            RankingRow.new(
              position:,
              team_id: team.id,
              name: team.name,
              sector_name: team.sector_name,
              wedge_name: team.wedge_name,
              house_block_names: team.house_block_names,
              tariki_houses: team.tariki_houses,
              total_houses: team.total_houses,
              mine: team.id == @team_id
            )
          end
        end
      end
    end
  end
end
