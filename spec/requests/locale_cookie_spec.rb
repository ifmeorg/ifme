# frozen_string_literal: true

describe 'Unknown locale cookie', type: :request do
  before { cookies[:locale] = 'xx' }

  it 'is ignored for a signed in user' do
    sign_in create(:user2, locale: 'en')

    get '/es'

    expect(response).to have_http_status(:found)
  end

  it 'falls back to the default locale when signed out' do
    get new_user_session_path

    expect(response.body).to include(I18n.t('account.sign_in', locale: :en))
  end
end
