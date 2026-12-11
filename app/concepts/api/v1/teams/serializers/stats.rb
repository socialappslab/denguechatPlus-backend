# frozen_string_literal: true

module Api
  module V1
    module Teams
      module Serializers
        class Stats < ApplicationSerializer
          set_type :team_stats

          attributes :houses_visited,
                     :houses_worked,
                     :containers_registered,
                     :positive_containers,
                     :wedge_total_houses
        end
      end
    end
  end
end
