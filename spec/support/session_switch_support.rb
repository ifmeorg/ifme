# frozen_string_literal: true

module SessionSwitchSupport
  def visit_as(target_user, url)
    retries = 0
    loop do
      page.driver.browser.manage.delete_all_cookies
      Warden.test_reset!
      login_as target_user
      visit url
      break if current_url == url
      raise "could not establish session for user #{target_user.id} at #{url}" if retries >= 5

      retries += 1
    end
  end
end

RSpec.configure do |config|
  config.include SessionSwitchSupport, type: :feature
end
