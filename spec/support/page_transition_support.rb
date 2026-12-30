# frozen_string_literal: true

module PageTransitionSupport
  def change_language(language_code)
    select = find('select[name=locale]')
    # Firefox fires `change` even when the selected option is clicked again,
    # which would start a reload that nothing here could wait for.
    return if select.value == language_code

    select.find("option[value='#{language_code}']").click
    # The app saves the locale, then reloads. Wait for the new page so later
    # steps don't run against the old one.
    expect(page).to have_css("html[lang='#{language_code}']", wait: 10)
    # React renders this after the document loads.
    find('select[name=locale]')
  end
end

RSpec.configure do |config|
  config.include PageTransitionSupport, type: :feature
end
