# frozen_string_literal: true
# == Schema Information
#
# Table name: who5_check_ins
#
#  id               :bigint           not null, primary key
#  cheerful_score   :integer          not null
#  calm_score       :integer          not null
#  active_score     :integer          not null
#  rested_score     :integer          not null
#  interested_score :integer          not null
#  created_at       :datetime         not null
#  updated_at       :datetime         not null
#  user_id          :bigint           not null
#

class Who5CheckIn < ApplicationRecord
  ITEM_ATTRIBUTES = %w[
    cheerful_score
    calm_score
    active_score
    rested_score
    interested_score
  ].freeze

  belongs_to :user

  ITEM_ATTRIBUTES.each do |attr|
    validates attr, presence: true, inclusion: { in: 0..5 }
  end

  USER_DATA_ATTRIBUTES = %w[
    id
    cheerful_score
    calm_score
    active_score
    rested_score
    interested_score
    created_at
    updated_at
  ].map!(&:freeze).freeze

  def total_score
    ITEM_ATTRIBUTES.sum { |attr| send(attr) }
  end

  def percentage_score
    total_score * 4
  end
end
