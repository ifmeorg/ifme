# frozen_string_literal: true
# == Schema Information
#
# Table name: who5_check_ins
#
#  id                            :bigint           not null, primary key
#  cheerful_score                :integer          not null
#  calm_score                    :integer          not null
#  active_score                  :integer          not null
#  rested_score                  :integer          not null
#  interested_score              :integer          not null
#  crisis_prevention_acknowledged :boolean         not null, default(false)
#  created_at                    :datetime         not null
#  updated_at                    :datetime         not null
#  user_id                       :bigint           not null
#

class Who5CheckIn < ApplicationRecord
  ITEM_ATTRIBUTES = %w[
    cheerful_score
    calm_score
    active_score
    rested_score
    interested_score
  ].freeze

  include CrisisPreventable

  belongs_to :user

  scope :recent, -> { order('created_at DESC') }

  validates(*ITEM_ATTRIBUTES, inclusion: { in: 0..5 })
  validate :scores_must_be_integers

  USER_DATA_ATTRIBUTES = (%w[id] + ITEM_ATTRIBUTES + %w[created_at updated_at]).freeze

  # Per the WHO-5's own published interpretation guidance: a raw score below
  # this is a cue to screen further for depression, as is any single item
  # answered 0 or 1, even when the total score is otherwise not low.
  LOW_SCORE_RAW_THRESHOLD = 13

  def total_score
    ITEM_ATTRIBUTES.sum { |attr| send(attr) }
  end

  def percentage_score
    total_score * 4
  end

  def low_score?
    total_score < LOW_SCORE_RAW_THRESHOLD || ITEM_ATTRIBUTES.any? { |attr| send(attr) <= 1 }
  end

  private

  def scores_must_be_integers
    ITEM_ATTRIBUTES.each do |attribute|
      raw_score = public_send("#{attribute}_before_type_cast")
      next if raw_score.blank? || raw_score.to_s.match?(/\A[+-]?\d+\z/)

      errors.add(attribute, :invalid)
    end
  end
end
