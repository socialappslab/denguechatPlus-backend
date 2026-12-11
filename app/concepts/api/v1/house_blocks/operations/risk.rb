# frozen_string_literal: true

module Api
  module V1
    module HouseBlocks
      module Operations
        class Risk < ApplicationOperation
          include Dry::Transaction

          tee :params
          step :validate_schema
          step :find_house_block
          step :check_authorization
          step :gather_information

          def params(input)
            @ctx = {}
            @params = to_snake_case(input[:params])
            @params.delete(:action)
            @params.delete(:controller)
            @current_user = input[:current_user]
          end

          def validate_schema
            @ctx['contract.default'] = Api::V1::HouseBlocks::Contracts::Risk.kall(@params)
            is_valid = @ctx['contract.default'].success?
            return Success({ ctx: @ctx, type: :success }) if is_valid

            Failure({ ctx: @ctx, type: :invalid }) unless is_valid
          end

          def find_house_block
            @house_block = HouseBlock.find_by(id: @params[:id])
            return Success({ ctx: @ctx, type: :success }) if @house_block

            Failure({ ctx: @ctx, type: :not_found })
          end

          def check_authorization
            return Success({ ctx: @ctx, type: :success }) if @current_user.has_role?(:admin)
            return Success({ ctx: @ctx, type: :success }) if assigned_to_user_or_team?

            errors = ErrorFormater.new_error(
              field: :base,
              msg: 'Not authorized to access risk for this house block',
              custom_predicate: :unauthorized?
            )
            Failure({ ctx: @ctx, type: :unauthorized, errors: errors })
          end

          def gather_information
            attrs = @ctx['contract.default'].values.data
            @ctx[:data] = Api::V1::HouseBlocks::Queries::Risk.call(@house_block.id, from: attrs[:from], to: attrs[:to])
            Success({ ctx: @ctx, type: :success })
          end

          private

          # A block has no team of its own; it belongs to the teams whose members are assigned to it.
          def assigned_to_user_or_team?
            profile = @current_user.user_profile
            UserProfileHouseBlock.joins(:user_profile)
                                 .where(house_block_id: @house_block.id)
                                 .exists?(['user_profiles.id = :id OR user_profiles.team_id = :team_id',
                                           { id: profile&.id, team_id: profile&.team_id }])
          end
        end
      end
    end
  end
end
