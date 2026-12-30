describe 'Pusher', type: :request do

  before do
    Pusher.app_id = ""
    Pusher.key = ""
    Pusher.secret = ""
  end

  let(:user) { create(:user) }

  describe 'auth' do
    context 'when the user is logged in' do
      before { sign_in user }

      it 'returns the pusher auth token in json for the user\'s own channel' do
        post pusher_auth_path, params: { channel_name: "private-#{user.id}", socket_id: '123.456' }
        json = JSON.parse(response.body)

        expect(json['auth']).to_not be_nil
      end

      it 'returns an error if channel_name is not passed' do
        post pusher_auth_path, params: { socket_id: '123.456' }
        json = JSON.parse(response.body)

        expect(response).to have_http_status("400")
        expect(json['channel_name']).to eq([I18n.t('errors.empty_params')])
      end

      it 'returns an error if socket_id is not passed' do
        post pusher_auth_path, params: { channel_name: "private-#{user.id}" }
        json = JSON.parse(response.body)

        expect(response).to have_http_status("400")
        expect(json['socket_id']).to eq([I18n.t('errors.empty_params')])
      end

      it 'returns an error if channel_name or socket_id is empty' do
        post pusher_auth_path, params: { channel_name: '', socket_id: '' }
        json = JSON.parse(response.body)

        expect(response).to have_http_status("400")
        expect(json['channel_name']).to eq([I18n.t('errors.empty_params')])
        expect(json['socket_id']).to eq([I18n.t('errors.empty_params')])
      end

      context 'when the channel does not belong to the current user' do
        let(:another_user) { create(:user) }

        it 'does not authenticate for another user\'s channel' do
          post pusher_auth_path, params: { channel_name: "private-#{another_user.id}", socket_id: '123.456' }

          expect(response).to have_http_status(:forbidden)
        end

        it 'does not authenticate for an arbitrary channel name' do
          post pusher_auth_path, params: { channel_name: 'channel_one', socket_id: '123.456' }

          expect(response).to have_http_status(:forbidden)
        end
      end
    end

    context 'with forgery protection enabled' do
      # It is off in the test environment, so switch it on for these examples
      around do |example|
        original = ActionController::Base.allow_forgery_protection
        ActionController::Base.allow_forgery_protection = true
        example.run
      ensure
        ActionController::Base.allow_forgery_protection = original
      end

      before { sign_in user }

      let(:auth_params) { { channel_name: "private-#{user.id}", socket_id: '123.456' } }

      it 'rejects a request without a CSRF token' do
                post pusher_auth_path, params: auth_params

        expect(response).to have_http_status(422)
        expect(response.body).to include('InvalidAuthenticityToken')
      end

      it 'accepts a request with the CSRF token from the page' do
        get root_path
        token = Nokogiri::HTML(response.body).at('meta[name="csrf-token"]')['content']

        post pusher_auth_path, params: auth_params, headers: { 'X-CSRF-Token' => token }

        expect(response).to have_http_status(:ok)
        expect(JSON.parse(response.body)['auth']).to_not be_nil
      end
    end

    context 'when the user is not logged in' do

      it 'returns a login redirect' do
        post pusher_auth_path, params: { channel_name: 'channel_one', socket_id: '123.456' }

        expect(response).to have_http_status(302)
      end
    end

  end
end
