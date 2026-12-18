# frozen_string_literal: true

class AddStartsAtToRewardTypes < ActiveRecord::Migration[7.1]
  def change
    add_column :reward_types, :starts_at, :datetime
  end
end
