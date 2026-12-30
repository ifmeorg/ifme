# frozen_string_literal: true

# Runs the real OmniAuth strategies from the request phase through the callback.
# Only the HTTP layer under the OAuth2 client is stubbed, so no request leaves
# the test process.
describe 'OmniAuth token exchange', type: :request do
  let(:stubs) { Faraday::Adapter::Test::Stubs.new }
  let(:email) { 'oauth_exchange@example.com' }
  let(:token_requests) { [] }

  before do
    test_stubs = stubs
    allow_any_instance_of(OAuth2::Client).to receive(:connection).and_wrap_original do |original|
      Faraday.new(original.receiver.site) do |builder|
        builder.request :url_encoded
        builder.adapter :test, test_stubs
      end
    end

    # The app reads its credentials from ENV at boot, which is empty in tests.
    allow_any_instance_of(strategy).to receive(:call!).and_wrap_original do |original, env|
      options = original.receiver.options.dup
      options.client_id = 'test-client-id'
      options.client_secret = 'test-client-secret'
      original.receiver.instance_variable_set(:@options, options)
      original.call(env)
    end

    # Stops CarrierWave from downloading the provider's avatar.
    allow_any_instance_of(OmniauthCallbacksController).to receive(:upload_avatar)
  end

  def json(body, status = 200)
    [status, { 'Content-Type' => 'application/json' }, body.to_json]
  end

  def stub_token_endpoint(url, body, status = 200)
    stubs.post(url) do |env|
      token_requests << {
        params: Rack::Utils.parse_query(env.body),
        authorization: env.request_headers['Authorization']
      }
      json(body, status)
    end
  end

  def sign_in_with(provider, state: nil, params: {})
    post "/users/auth/#{provider}", params: params
    query = Rack::Utils.parse_query(URI.parse(response.location).query)
    get "/users/auth/#{provider}/callback",
        params: { code: 'auth-code', state: state || query['state'] }
  end

  shared_examples 'a provider sign-in' do |provider|
    it 'accepts an invitation through the sign-in round trip' do
      invitee = User.invite!({ email: email }, create(:user1))
      stub_token_endpoint(token_url, { access_token: 'access', expires_in: 3600 })

      sign_in_with(provider, params: { invitation_token: invitee.raw_invitation_token })

      expect(invitee.reload.invitation_accepted_at).to be_present
    end

    it 'can be started repeatedly from a page with a long URL' do
      referer = "http://www.example.com/users/sign_in?q=#{'a' * 3000}"

      statuses = Array.new(4) do
        post "/users/auth/#{provider}", headers: { 'HTTP_REFERER' => referer }
        response.status
      end

      expect(statuses).to all(eq(302))
    end
  end

  def expect_credentials_in_body(provider)
    expect(token_requests.size).to eq(1)
    expect(token_requests.first[:authorization]).to be_nil
    expect(token_requests.first[:params]).to include(
      'grant_type' => 'authorization_code',
      'code' => 'auth-code',
      'client_id' => 'test-client-id',
      'client_secret' => 'test-client-secret',
      'redirect_uri' => "http://www.example.com/users/auth/#{provider}/callback"
    )
  end

  context 'with Google' do
    let(:strategy) { OmniAuth::Strategies::GoogleOauth2 }
    let(:token_url) { 'https://oauth2.googleapis.com/token' }
    let(:id_token) do
      claims = {
        iss: 'https://accounts.google.com',
        aud: 'test-client-id',
        sub: 'google-uid',
        exp: 1.hour.from_now.to_i
      }
      JWT.encode(claims, 'unused', 'HS256')
    end

    before do
      stubs.post('https://www.googleapis.com/oauth2/v3/tokeninfo') do
        json(scope: 'email profile')
      end
      stubs.get('https://www.googleapis.com/oauth2/v3/userinfo') do
        json(sub: 'google-uid', name: 'Google User', email: email, email_verified: true,
             picture: 'https://lh3.googleusercontent.com/a/avatar=s96-c')
      end
    end

    it_behaves_like 'a provider sign-in', 'google_oauth2'

    it 'keeps the size on the avatar URL' do
      stub_token_endpoint(token_url, { access_token: 'access', expires_in: 3600 })

      sign_in_with('google_oauth2')

      expect(request.env['omniauth.auth'].info.image)
        .to eq('https://lh3.googleusercontent.com/a/avatar=s96-c')
    end

    it 'asks Google for offline access to the profile, email and calendar' do
      post '/users/auth/google_oauth2'

      location = URI.parse(response.location)
      expect("#{location.host}#{location.path}").to eq('accounts.google.com/o/oauth2/auth')
      expect(Rack::Utils.parse_query(location.query)).to include(
        'access_type' => 'offline',
        'prompt' => 'select_account',
        'scope' => %w[userinfo.email userinfo.profile calendar]
                   .map { |name| "https://www.googleapis.com/auth/#{name}" }.join(' ')
      )
    end

    it 'exchanges the code and saves the tokens' do
      stub_token_endpoint(
        token_url,
        { access_token: 'google-access', refresh_token: 'google-refresh',
          expires_in: 3600, token_type: 'Bearer', id_token: id_token }
      )

      sign_in_with('google_oauth2')

      expect_credentials_in_body('google_oauth2')
      expect(User.find_by(email: email)).to have_attributes(
        provider: 'google_oauth2',
        uid: 'google-uid',
        name: 'Google User',
        token: 'google-access',
        refresh_token: 'google-refresh'
      )
      expect(User.find_by(email: email).access_expires_at)
        .to be_within(1.minute).of(1.hour.from_now)
      expect(controller.current_user).to eq(User.find_by(email: email))
    end

    it 'does not sign in when Google rejects the code' do
      stub_token_endpoint(token_url, { error: 'invalid_grant' }, 400)

      expect { sign_in_with('google_oauth2') }.not_to change(User, :count)
      expect(token_requests.size).to eq(1)
      expect(response).to redirect_to(new_user_session_path)
    end

    it 'does not exchange the code when the state does not match' do
      stub_token_endpoint(token_url, {})

      expect { sign_in_with('google_oauth2', state: 'forged') }.not_to change(User, :count)
      expect(token_requests).to be_empty
      expect(response).to redirect_to(new_user_session_path)
    end
  end

  context 'with Facebook' do
    let(:strategy) { OmniAuth::Strategies::Facebook }
    let(:token_url) { 'https://graph.facebook.com/v2.11/oauth/access_token' }
    let(:profile_requests) { [] }

    before do
      stubs.get('https://graph.facebook.com/v2.11/me') do |env|
        profile_requests << env.request_headers['Authorization']
        json(id: 'facebook-uid', name: 'Facebook User', email: email)
      end
    end

    it_behaves_like 'a provider sign-in', 'facebook'

    it 'exchanges the code and saves the token' do
      stub_token_endpoint(
        token_url,
        { access_token: 'facebook-access', expires_in: 5_183_944, token_type: 'bearer' }
      )

      sign_in_with('facebook')

      expect_credentials_in_body('facebook')
      expect(profile_requests).to eq(['OAuth facebook-access'])
      expect(User.find_by(email: email)).to have_attributes(
        provider: 'facebook',
        uid: 'facebook-uid',
        name: 'Facebook User',
        token: 'facebook-access',
        refresh_token: nil
      )
      expect(controller.current_user).to eq(User.find_by(email: email))
    end

    it 'does not sign in when Facebook rejects the code' do
      stub_token_endpoint(token_url, { error: { message: 'Invalid code' } }, 400)

      expect { sign_in_with('facebook') }.not_to change(User, :count)
      expect(token_requests.size).to eq(1)
      expect(response).to redirect_to(new_user_session_path)
    end
  end
end
