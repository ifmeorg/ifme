# frozen_string_literal: true

require 'active_support/testing/time_helpers'

describe 'Session timeout message locale', type: :request do
  include ActiveSupport::Testing::TimeHelpers

  let(:user) { create :user2 }

  around do |example|
    I18n.with_locale(:es) { example.run }
  end

  after { travel_back }

  def time_out
    sign_in user
    get moments_path
    travel Devise.timeout_in + 1.minute
    # another request used this thread in the meantime
    I18n.locale = :es
    get moments_path
  end

  def timeout_message(locale)
    I18n.t('devise.failure.timeout', locale:)
  end

  it 'uses the default locale, not the one left over on the thread' do
    time_out

    expect(flash[:alert]).to eq(timeout_message(:en))
  end

  it 'uses the locale of the request that timed out' do
    cookies[:locale] = 'fr'

    time_out

    expect(flash[:alert]).to eq(timeout_message(:fr))
  end

  it 'does not leave its locale behind' do
    cookies[:locale] = 'fr'

    get new_user_session_path

    expect(I18n.locale).to eq(:es)
  end
end
