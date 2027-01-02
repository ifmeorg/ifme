# frozen_string_literal: true
class ApplicationController < ActionController::Base
  include Pagy::Method
  include ActionView::Helpers::DateHelper
  include ActionView::Helpers::TextHelper
  include PageRedirectConcern
  include FindResourceConcern
  include PausedAccountConcern
  include CommentsHelper
  include CommentsFormHelper
  include TagsHelper
  include MostFocusHelper

  # Wraps every other callback: checking who is signed in can time the session
  # out, and Devise words that message in whatever locale is current.
  prepend_around_action :with_request_locale
  protect_from_forgery with: :exception
  before_action :configure_permitted_parameters, if: :devise_controller?
  before_action :if_not_signed_in, unless: :devise_controller?
  before_action :set_sentry_context, if: proc { Rails.env.production? }
  before_action :set_locale
  before_action :restrict_paused_account
  around_action :with_timezone

  private

  def with_timezone(&)
    timezone = Time.find_zone(cookies[:timezone])
    Time.use_zone(timezone, &)
  end

  # The cookie's locale, or the default if it names one we don't have.
  def browser_locale
    cookie = cookies[:locale]
    I18n.locale_available?(cookie) ? cookie : I18n.default_locale
  end

  # The locale known without loading the user. It also restores the previous
  # locale afterwards, so one request's choice can't reach the next.
  def with_request_locale(&)
    I18n.with_locale(browser_locale, &)
  end

  def set_locale
    @locale = I18n.locale = locale
    @locales = Rails.application.config.i18n.available_locales
  end

  def configure_permitted_parameters
    common = %i[location name email password
                password_confirmation current_password]
    configure_for_account_update(common)
    configure_for_sign_up(common)
    configure_for_accept_invitation
  end

  def set_sentry_context
    Sentry.set_user(id: current_user.id) if user_signed_in?
    Sentry.set_extras(params: params.to_unsafe_h, url: request.url)
  end

  def locale
    current_user&.locale || browser_locale
  end

  def configure_for_account_update(common)
    devise_parameter_sanitizer.permit :account_update,
                                      keys: %i[about avatar
                                               remove_avatar comment_notify
                                               ally_notify group_notify
                                               meeting_notify] + common
  end

  def configure_for_sign_up(common)
    devise_parameter_sanitizer.permit :sign_up, keys: common
  end

  def configure_for_accept_invitation
    devise_parameter_sanitizer.permit :accept_invitation,
                                      keys: %i[name password
                                               password_confirmation
                                               invitation_token]
  end

  def after_sign_in_path_for(resource)
    cookies[:pwned] = { value: true, expires: 10.minutes.from_now } if resource.respond_to?(:pwned?) && resource.pwned?

    super
  end

  # Matches the storage key the frontend's useAutoSave hook derives from a
  # form's own action path plus the signed-in user's id (see Form/utils.js
  # and useAutoSave.js), so a confirmed save only ever clears that same
  # user's draft for that form, never another account's on a shared browser.
  def autosave_key_for_path(path)
    segment = path.to_s.split('/').compact_blank.first || 'form'
    key = "ifme_autosave_#{segment}"
    user_signed_in? ? "#{key}_#{current_user.id}" : key
  end
end
