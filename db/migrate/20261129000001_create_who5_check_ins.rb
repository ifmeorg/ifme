# frozen_string_literal: true
class CreateWho5CheckIns < ActiveRecord::Migration[7.0]
  def change
    create_table :who5_check_ins do |t|
      t.integer :cheerful_score, null: false
      t.integer :calm_score, null: false
      t.integer :active_score, null: false
      t.integer :rested_score, null: false
      t.integer :interested_score, null: false
      t.references :user, foreign_key: true, null: false

      t.timestamps
    end
    add_index :who5_check_ins, %i[user_id created_at]
  end
end
