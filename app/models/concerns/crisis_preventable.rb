# frozen_string_literal: true
module CrisisPreventable
  extend ActiveSupport::Concern

  CRISIS_PREVENTION_WINDOW = 1.month

  included do
    scope :recent_unacknowledged, lambda {
      where(crisis_prevention_acknowledged: false).where('created_at >= ?', CRISIS_PREVENTION_WINDOW.ago)
    }
  end
end
