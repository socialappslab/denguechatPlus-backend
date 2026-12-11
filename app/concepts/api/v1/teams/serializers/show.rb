# frozen_string_literal: true

module Api
  module V1
    module Teams
      module Serializers
        class Show < ApplicationSerializer
          set_type :team

          attributes :name

          attribute :members do |brigade, params|
            members = brigade.members
                             .includes(user_account: :roles)
                             .order(Arel.sql('LOWER(user_profiles.first_name), LOWER(user_profiles.last_name), ' \
                                             'user_profiles.id'))
                             .to_a
            progress = Api::V1::Rewards::Serializers::Earned.call(
              members.filter_map { |user| user.user_account&.id },
              language: params&.dig(:language) || 'es'
            )

            members.map do |user|
              {
                id: user.id,
                userAccountId: user.user_account.id,
                userProfileId: user.id,
                fullName: "#{user.first_name} #{user.last_name}",
                avatarUrl: user.avatar_url,
                rol: user.user_account&.role&.name
              }.merge(progress.fetch(user.user_account.id))
            end
          end

          attribute :organizations do |brigade|
            next if brigade.organization.nil?

            {
              id: brigade.organization.id,
              name: brigade.organization.name
            }
          end

          attribute :sector do |brigade|
            next if brigade.sector.nil?

            {
              id: brigade.sector.id,
              name: brigade.sector.name
            }
          end

          attribute :wedge do |brigade|
            next if brigade.wedge.nil?

            {
              id: brigade.wedge.id,
              name: brigade.wedge.name
            }
          end

          attribute :visits do |brigade|
            Visit.where(team_id: brigade.id).count
          end

          attribute :visits do |brigade|
            Visit.where(team_id: brigade.id).count
          end

          attribute :sites_statuses do |brigade|
            House.where(team_id: brigade.id)
                 .group(:status)
                 .count
          end
        end
      end
    end
  end
end
