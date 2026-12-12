# frozen_string_literal: true

module Api
  module V1
    class WedgesController < AuthorizedApiController
      def stats
        endpoint operation: Api::V1::Wedges::Operations::Stats,
                 renderer_options: { serializer: Api::V1::Wedges::Serializers::Stats },
                 options: { current_user: }
      end
    end
  end
end
