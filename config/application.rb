# frozen_string_literal: true

require_relative "boot"
require_relative "locale"
require "logger"
require "rails"
# Active Storage, Action Mailbox and Action Text are deliberately not loaded:
# the app does not use them (avatars go through CarrierWave and Cloudinary).
require "active_model/railtie"
require "active_job/railtie"
require "active_record/railtie"
require "action_controller/railtie"
require "action_mailer/railtie"
require "action_view/railtie"
require "action_cable/engine"
require "rails/test_unit/railtie"

# Require the gems listed in Gemfile, including any gems
# you've limited to :test, :development, or :production.
Bundler.require(*Rails.groups)

module Ifme
  class Application < Rails::Application
    # Initialize configuration defaults for originally generated Rails version.
    config.load_defaults 7.1

    # No worker process is deployed, so jobs run on a thread in the web process
    config.active_job.queue_adapter =
      ActiveJob::QueueAdapters::AsyncAdapter.new(max_threads: 1)

    # Please, add to the `ignore` list any other `lib` subdirectories that do
    # not contain `.rb` files, or that should not be reloaded or eager loaded.
    # Common ones are `templates`, `generators`, or `middleware`, for example.
    config.autoload_lib(ignore: %w(assets tasks))

    # Configuration for the application, engines, and railties goes here.
    #
    # These settings can be overridden in specific environments using the files
    # in config/environments, which are processed later.
    #
    # config.time_zone = "Central Time (US & Canada)"
    # config.eager_load_paths << Rails.root.join("extras")

    config.exceptions_app = routes

    config.autoload_paths << Rails.root.join('lib')

    config.action_view.field_error_proc = proc { |html_tag|
      if html_tag.to_s.include?('label')
        %(<div class="errorField">#{html_tag}</div>).html_safe
      else
        html_tag.to_s.html_safe
      end
    }

    config.action_dispatch.default_headers = {
      'X-Frame-Options' => 'SAMEORIGIN',
      'X-XSS-Protection' => '1; mode=block',
      'X-Content-Type-Options' => 'nosniff',
      'X-Permitted-Cross-Domain-Policies' => 'none',
      'Referrer-Policy' => 'strict-origin-when-cross-origin',
      'Strict-Transport-Security' => 'max-age=31536000'
    }

    config.middleware.use Rack::Deflater,
                          include: %w[text/html application/json image/svg+xml]

    config.i18n.available_locales = Locale.available_locales.sort_by(&:swapcase).map &:to_sym
    config.i18n.default_locale = :en

    config.action_view.sanitized_allowed_tags = Rails::Html::Sanitizer.white_list_sanitizer.allowed_tags + ['strike', 'u']

    config.content_security_policy_nonce_generator = ->(_request) { SecureRandom.base64(16) }
    config.content_security_policy_nonce_directives = %w[script-src]

    config.to_prepare do
      Devise::Mailer.layout 'mailer'
    end

    config.active_support.cache_format_version = 7.1
  end
end
