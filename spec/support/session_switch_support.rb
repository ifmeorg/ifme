# frozen_string_literal: true

module SessionSwitchSupport
  def visit_as(target_user, url)
    login_as target_user
    visit url
    retries = 0
    until current_url == url
      raise "could not establish session for user #{target_user.id} at #{url}" if retries >= 3

      login_as target_user
      visit url
      retries += 1
    end
  end
end

RSpec.configure do |config|
  config.include SessionSwitchSupport, type: :feature
end
