# frozen_string_literal: true
FactoryBot.define do
  factory :who5_check_in do
    cheerful_score { 3 }
    calm_score { 3 }
    active_score { 3 }
    rested_score { 3 }
    interested_score { 3 }

    trait :with_user do
      user { create(:user1) }
    end
  end
end
