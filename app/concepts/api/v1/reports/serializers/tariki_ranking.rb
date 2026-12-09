# frozen_string_literal: true

module Api
  module V1
    module Reports
      module Serializers
        class TarikiRanking
          include Alba::Resource
          transform_keys :lower_camel

          attributes :position, :team_id, :name, :sector_name, :wedge_name, :house_block_names,
                     :tariki_houses, :total_houses, :mine
        end
      end
    end
  end
end
