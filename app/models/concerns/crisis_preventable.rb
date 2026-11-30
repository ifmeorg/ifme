# frozen_string_literal: true
module CrisisPreventable
  extend ActiveSupport::Concern

  CRISIS_PREVENTION_WINDOW = 1.month

  included do
    scope :within_crisis_prevention_window, lambda {
      where('created_at >= ?', CRISIS_PREVENTION_WINDOW.ago)
    }
    scope :recent_unacknowledged, lambda {
      within_crisis_prevention_window.where(crisis_prevention_acknowledged: false)
    }
  end
end
