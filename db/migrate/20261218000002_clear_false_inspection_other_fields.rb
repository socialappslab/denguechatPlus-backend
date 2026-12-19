# frozen_string_literal: true

# The bulk upload stored the boolean `false` of an empty "Otro" cell as the text "f".
class ClearFalseInspectionOtherFields < ActiveRecord::Migration[7.1]
  COLUMNS = %i[other_protection other_elimination_method water_source_other].freeze

  def up
    COLUMNS.each do |column|
      cleared = Inspection.unscoped.where(column => 'f').update_all(column => nil)
      say "#{column}: cleared #{cleared} rows"
    end
  end

  def down; end
end
