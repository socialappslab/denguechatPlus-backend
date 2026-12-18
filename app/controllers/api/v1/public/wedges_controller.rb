# frozen_string_literal: true

module Api
  module V1
    module Public
      class WedgesController < ApiController
        def index
          endpoint operation: Api::V1::Wedges::Operations::Index,
                   renderer_options: { serializer: Api::V1::Wedges::Serializers::Index }
        end
      end
    end
  end
end
