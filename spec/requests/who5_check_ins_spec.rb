# frozen_string_literal: true

describe 'Who5CheckIns', type: :request do
  let(:user) { create(:user1) }
  let(:valid_who5_check_in_params) { attributes_for(:who5_check_in) }
  let(:invalid_who5_check_in_params) do
    { cheerful_score: nil, calm_score: nil, active_score: nil, rested_score: nil, interested_score: nil }
  end

  describe '#new' do
    context 'when the user is logged in' do
      it 'renders the page' do
        sign_in user
        get new_who5_check_in_path
        expect(response).to render_template(:new)
        expect(response.body).to include('Suggested citation:')
        expect(response.body).to include('World Health Organization.')
        expect(response.body).to include('CC BY-NC-SA 3.0 IGO')
        expect(response.body).to include('The original English edition shall be the binding and authentic edition.')
      end
    end

    context 'when the user is not logged in' do
      before { get new_who5_check_in_path }
      it_behaves_like :with_no_logged_in_user
    end
  end

  describe '#create' do
    context 'when the user is logged in' do
      context 'when valid params are supplied' do
        it 'creates a check-in for the current user and redirects to the profile' do
          expect(Who5CheckIn.all.count).to eq 0
          sign_in user
          post who5_check_ins_path, params: { who5_check_in: valid_who5_check_in_params }
          expect(Who5CheckIn.all.count).to eq 1
          expect(Who5CheckIn.first.user_id).to eq user.id
          expect(response).to redirect_to profile_index_path(uid: user.uid)
        end

        it 'sets the autosave draft to be cleared once the redirect lands' do
          sign_in user
          post who5_check_ins_path, params: { who5_check_in: valid_who5_check_in_params }
          expect(flash[:autosave_clear_key]).to be_present
        end
      end

      context 'when invalid params are supplied' do
        it 're-renders the creation form' do
          expect(Who5CheckIn.all.count).to eq 0
          sign_in user
          post who5_check_ins_path, params: { who5_check_in: invalid_who5_check_in_params }
          expect(response).to render_template(:new)
          expect(assigns(:who5_check_in).errors).not_to be_empty
          expect(Who5CheckIn.all.count).to eq 0
        end

        it 'preserves the answers that were filled in' do
          sign_in user
          partial_params = valid_who5_check_in_params.merge(interested_score: nil)
          post who5_check_ins_path, params: { who5_check_in: partial_params }
          expect(response.body).to match(/"name":"who5_check_in\[cheerful_score\]".*?"value":"#{partial_params[:cheerful_score]}"/)
        end

        it 'defers clearing the autosave draft instead of clearing it eagerly' do
          sign_in user
          post who5_check_ins_path, params: { who5_check_in: invalid_who5_check_in_params }
          expect(response.body).to include('"deferAutosaveClear":true')
        end
      end

      context 'when the user_id is hacked' do
        it 'creates a new check-in, ignoring the user_id parameter' do
          another_user = create(:user2)
          hacked_params = valid_who5_check_in_params.merge(user_id: another_user.id)
          sign_in user
          post who5_check_ins_path, params: { who5_check_in: hacked_params }
          expect(Who5CheckIn.first.user_id).to eq user.id
        end
      end
    end

    context 'when the user is not logged in' do
      before { post who5_check_ins_path, params: { who5_check_in: valid_who5_check_in_params } }
      it_behaves_like :with_no_logged_in_user
    end
  end
end
