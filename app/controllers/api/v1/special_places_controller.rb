# frozen_string_literal: true

module Api
  module V1
    class SpecialPlacesController < AuthorizedApiController
      def index
        endpoint operation: Api::V1::SpecialPlaces::Operations::Index,
                 renderer_options: { serializer: Api::V1::SpecialPlaces::Serializers::Index },
                 options: { current_user: }
      end
    end
  end
end
