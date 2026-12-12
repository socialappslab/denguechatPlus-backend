# frozen_string_literal: true

module Api
  module V1
    class NeighborhoodsController < AuthorizedApiController
      skip_before_action :check_permissions!, only: %i[list_by_iquitos_location]
      skip_before_action :authorize_access_request!, only: %i[list_by_iquitos_location]
      def list_by_iquitos_location
        endpoint operation: Api::V1::Neighborhoods::Operations::ListByIquitosLocation,
                 renderer_options: { serializer: Api::V1::Neighborhoods::Serializers::Index },
                 options: { current_user: }
      end
    end
  end
end
