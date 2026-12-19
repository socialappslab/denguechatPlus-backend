# frozen_string_literal: true

class GrantVisitsBulkUploadToFacilitador < ActiveRecord::Migration[7.1]
  def up
    permission = Permission.find_or_create_by!(name: 'bulk_upload', resource: 'visits')

    Role.where(name: 'facilitador').find_each do |role|
      role_permissions = role.permissions
      role_permissions << permission unless role_permissions.exists?(permission.id)
    end
  end

  def down
    permission = Permission.find_by(name: 'bulk_upload', resource: 'visits')
    return unless permission

    Role.where(name: 'facilitador').find_each { |role| role.permissions.delete(permission) }
  end
end
