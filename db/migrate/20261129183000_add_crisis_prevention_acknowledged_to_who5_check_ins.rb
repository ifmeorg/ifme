# frozen_string_literal: true
class AddCrisisPreventionAcknowledgedToWho5CheckIns < ActiveRecord::Migration[7.0]
  def change
    add_column :who5_check_ins, :crisis_prevention_acknowledged, :boolean, null: false, default: false
  end
end
