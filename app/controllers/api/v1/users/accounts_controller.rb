# frozen_string_literal: true

module Api
  module V1
    module Users
      class AccountsController < AuthorizedApiController
        skip_before_action :check_permissions!, only: [:create]
        skip_before_action :authorize_access_request!, only: [:create]
        def create
          endpoint operation: Api::V1::Users::Accounts::Operations::Create,
                   options: { current_user: },
                   renderer_options: { serializer: Api::V1::Users::Accounts::Serializers::UserAccount }
        end
      end
    end
  end
end
