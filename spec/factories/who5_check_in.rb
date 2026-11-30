# frozen_string_literal: true
FactoryBot.define do
  factory :who5_check_in do
    transient do
      score { 3 }
    end

    cheerful_score { score }
    calm_score { score }
    active_score { score }
    rested_score { score }
    interested_score { score }

    trait :with_user do
      user { create(:user1) }
    end
  end
end
