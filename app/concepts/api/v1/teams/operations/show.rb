# frozen_string_literal: true

module Api
  module V1
    module Teams
      module Operations
        class Show < ApplicationOperation
          include Dry::Transaction

          tee :params
          step :find_team

          def params(input)
            @ctx = {}
            @params = to_snake_case(input[:params])
            language = @params[:language]
            @ctx[:expose] = { language: language.in?(%w[en es pt]) ? language : 'es' }
          end

          def find_team
            @ctx[:data] = Team.find_by(id: @params[:id], deleted_at: nil)
            if @ctx[:data].nil?
              Failure({ ctx: @ctx, type: :not_found })
            else
              Success({ ctx: @ctx, type: :success })
            end
          end
        end
      end
    end
  end
end
