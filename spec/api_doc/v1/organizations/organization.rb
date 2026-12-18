# frozen_string_literal: true

module ApiDoc
  module V1
    module Organization
      extend ::Dox::DSL::Syntax

      ENDPOINT = '/organizations'

      document :api do
        resource 'Organizations' do
          endpoint ENDPOINT
          group 'Organizations'
        end
      end

      document :index do
        action 'View the list of all organizations' do
          path "#{ENDPOINT}{?page}{?filter}"
          params(
            **jsonapi_pagination,

            **json_filter(
              name: 'name'
            )
          )
        end
      end
    end
  end
end
