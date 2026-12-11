# frozen_string_literal: true

module Api
  module V1
    module Reports
      module Operations
        class TarikiRanking < ApplicationOperation
          include Dry::Transaction

          DEFAULT_LIMIT = 10

          tee :params
          step :validate_schema
          step :gather_information

          def params(input)
            @ctx = {}
            @params = to_snake_case(input[:params])
            @current_user = input[:current_user]
          end

          def validate_schema
            @ctx['contract.default'] = Api::V1::Reports::Contracts::TarikiRanking.kall(@params)
            is_valid = @ctx['contract.default'].success?
            return Success({ ctx: @ctx, type: :success }) if is_valid

            Failure({ ctx: @ctx, type: :invalid }) unless is_valid
          end

          def gather_information
            limit = @ctx['contract.default'][:limit] || DEFAULT_LIMIT
            @ctx[:data] = Api::V1::Reports::Queries::TarikiRanking.call(@current_user, limit:)

            Success({ ctx: @ctx, type: :success })
          end
        end
      end
    end
  end
end
