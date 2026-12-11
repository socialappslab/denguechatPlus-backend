# frozen_string_literal: true

module Api
  module V1
    module HouseBlocks
      module Serializers
        class Risk < ApplicationSerializer
          set_type :house_block_risk

          attribute :start, &:start_counts
          attribute :end, &:end_counts
          attribute :transitions
        end
      end
    end
  end
end
