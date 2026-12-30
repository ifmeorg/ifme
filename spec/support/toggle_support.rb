# frozen_string_literal: true

module ToggleSupport
  def toggle_control(selector, attribute)
    control = find(selector)
    was = control[attribute]
    expected = was == 'true' ? 'false' : 'true'

    control.click
    retries = 0
    until page.has_css?("#{selector}[#{attribute}='#{expected}']", wait: 1)
      raise Capybara::ElementNotFound, "#{selector} never toggled" if retries >= 3

      find(selector).click
      retries += 1
    end
  end

  def toggle_accordion
    toggle_control('.accordion', :'aria-expanded')
  end

  def toggle_switch(id)
    toggle_control("##{id}", :'aria-checked')
  end
end

RSpec.configure do |config|
  config.include ToggleSupport, type: :feature
end
