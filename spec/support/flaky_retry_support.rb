# frozen_string_literal: true
require 'rspec/retry'

# Opt-in retry for individual examples tagged `flaky: true`. Scoped narrowly
# (not applied to all type: :feature specs) so an actual regression still
# fails the suite — this only absorbs environment-level noise in specs that
# assert on client-side React mounting, which this app never server-renders
# (see config.prerender = false in config/initializers/react_on_rails.rb).
RSpec.configure do |config|
  config.verbose_retry = true
  config.display_try_failure_messages = true

  config.around(:each, :flaky) do |example|
    example.run_with_retry retry: 3
  end
end
