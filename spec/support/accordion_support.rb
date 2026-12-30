# frozen_string_literal: true

module AccordionSupport
  def toggle_accordion
    accordion = find('.accordion')
    was_expanded = accordion[:'aria-expanded']
    expected = was_expanded == 'true' ? 'false' : 'true'

    accordion.click
    retries = 0
    until page.has_css?(".accordion[aria-expanded='#{expected}']", wait: 1)
      raise Capybara::ElementNotFound, 'accordion never toggled' if retries >= 3

      find('.accordion').click
      retries += 1
    end
  end
end

RSpec.configure do |config|
  config.include AccordionSupport, type: :feature
end
