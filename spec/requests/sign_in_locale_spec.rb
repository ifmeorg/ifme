# frozen_string_literal: true

describe 'Saved language at sign in', type: :request do
  let(:user) { create :user2, locale: 'es' }

  def sign_in_with_password
    post user_session_path,
         params: { user: { email: user.email, password: user.password } }
    # guards against passing only because the sign in failed
    expect(controller.current_user).to eq(user)
  end

  it 'is kept when the browser has no language cookie' do
    sign_in_with_password

    expect(user.reload.locale).to eq('es')
  end

  it 'is kept when the cookie names a language we do not have' do
    cookies[:locale] = 'xx'

    sign_in_with_password

    expect(user.reload.locale).to eq('es')
  end

  %w[fr en].each do |chosen|
    it "follows a language chosen before signing in: #{chosen}" do
      cookies[:locale] = chosen

      sign_in_with_password

      expect(user.reload.locale).to eq(chosen)
    end
  end
end
