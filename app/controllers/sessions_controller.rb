# frozen_string_literal: true

class SessionsController < Devise::SessionsController
  prepend_before_action :check_recaptcha, only: [:create]
  before_action :set_recaptcha, only: [:new] # rubocop:disable Rails/LexicallyScopedActionFilter
  prepend_before_action :invalidate_all_sessions, only: [:destroy] # rubocop:disable Rails/LexicallyScopedActionFilter

  def create
    super
    set_user_locale if user_signed_in?
  end

  private

  # A language chosen while signed out follows the user into their account.
  # With no usable choice, what the account already has stays.
  def set_user_locale
    chosen = cookies[:locale]
    current_user.update(locale: chosen) if I18n.locale_available?(chosen)
  end

  def check_recaptcha
    if recaptcha_required_for_user? && !verify_recaptcha
      self.resource = resource_class.new sign_in_params
      redirect_to new_session_path(resource_name, recaptcha: true)
    else
      cookies.delete(:login_recaptcha)
    end
  end

  def set_recaptcha
    return unless show_recaptcha?

    @display_recaptcha = true
    cookies.permanent[:login_recaptcha] = true
  end

  def show_recaptcha?
    RecaptchaService.recaptcha_configured? &&
      (cookies[:login_recaptcha] ||
      params[:recaptcha] ||
      recaptcha_required_for_user?)
  end

  def recaptcha_required_for_user?
    user = User.find_by(email: sign_in_params[:email])
    return false if user.nil?

    RecaptchaService.new(user).recaptcha_required_for_login?
  end

  def invalidate_all_sessions
    current_user.invalidate_all_sessions!
  end
end
