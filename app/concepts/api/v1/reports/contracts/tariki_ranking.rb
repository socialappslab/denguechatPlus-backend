# frozen_string_literal: true

module Api
  module V1
    module Reports
      module Contracts
        class TarikiRanking < Dry::Validation::Contract
          def self.kall(...)
            new.call(...)
          end

          params do
            optional(:limit).filled(:integer, gt?: 0)
          end
        end
      end
    end
  end
end
