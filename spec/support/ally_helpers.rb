# frozen_string_literal: true

module AllyHelpers
  def make_mutual_allies(user_one, user_two)
    create(:allyships_accepted, user: user_one, ally: user_two)
    create(:allyships_accepted, user: user_two, ally: user_one)
  end
end

RSpec.configure do |config|
  config.include AllyHelpers
end
