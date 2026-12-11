# frozen_string_literal: true

module Api
  module V1
    module Rewards
      module Serializers
        # The fields that describe a reward level, shared by every payload that lists levels.
        class Level
          def self.call(level, language:)
            {
              id: level.id,
              code: level.code,
              name: level.localized_name(language),
              threshold: level.threshold,
              position: level.position,
              imageUrl: url_for(level.image),
              colorPrimary: level.color_primary,
              colorSecondary: level.color_secondary,
              colorBackground: level.color_background,
              ringGradient: level.ring_gradient.to_s.split(',').map(&:strip)
            }
          end

          def self.url_for(attachment)
            return unless attachment.attached?

            Rails.application.routes.url_helpers.url_for(attachment)
          end
        end
      end
    end
  end
end
