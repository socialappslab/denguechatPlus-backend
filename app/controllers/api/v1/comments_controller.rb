# frozen_string_literal: true

module Api
  module V1
    class CommentsController < AuthorizedApiController
      def create
        endpoint operation: Api::V1::Comments::Operations::Create,
                 renderer_options: { serializer: Api::V1::Comments::Serializers::Show },
                 options: { current_user: }
      end

      def like
        endpoint operation: Api::V1::Comments::Operations::Like,
                 renderer_options: { serializer: Api::V1::Comments::Serializers::Show },
                 options: { current_user: }
      end

      def destroy
        endpoint operation: Api::V1::Comments::Operations::Destroy,
                 options: { current_user: }
      end
    end
  end
end
