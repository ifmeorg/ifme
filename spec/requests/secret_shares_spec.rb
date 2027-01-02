# frozen_string_literal: true

describe 'SecretShares', type: :request do
  describe 'POST create' do
    let(:moment) { create(:moment, :with_user) }

    context 'signed in as creator of the moment' do
      before { sign_in moment.user }

      it 'Creates Secret Share Identifier' do
        post secret_shares_path, params: { moment: moment.slug }

        expect(moment.reload.secret_share_identifier).not_to be_nil
        expect(response).to redirect_to moment_path(moment, anchor: 'secretShare')
      end
    end

    context 'signed in as another user' do
      let(:user) { create(:user) }

      before { sign_in user }

      it 'returns not found status' do
        post secret_shares_path, params: { moment: moment.slug }

        expect(response).to have_http_status(:not_found)
      end
    end

    context 'not signed in' do
      it 'does not create Secret Share Identifier' do
        post secret_shares_path, params: { moment: moment.slug }

        expect(moment.reload.secret_share_identifier).to be_nil
      end

      it 'redirects to sign in page' do
        post secret_shares_path, params: { moment: moment.slug }

        expect(response).to redirect_to new_user_session_path
      end
    end
  end

  describe 'GET show' do
    context 'secret share is valid' do
      let(:moment) do
        create(:moment, :with_user, :with_secret_share, :with_published_at)
      end

      it 'renders page' do
        get secret_share_path(id: moment.secret_share_identifier)

        expect(response).to be_successful
      end
    end

    {
      'the moment is a draft' => ->(m) { m.update_columns(published_at: nil) },
      'the author is banned' => ->(m) { m.user.update_columns(banned: true) }
    }.each do |state, change|
      context "when #{state}" do
        let(:moment) do
          create(:moment, :with_user, :with_secret_share, :with_published_at)
        end

        it 'returns not found' do
          change.call(moment)

          get secret_share_path(id: moment.secret_share_identifier)

          expect(response).to have_http_status(:not_found)
        end
      end
    end

    context 'no secret share' do
      it 'returns not found status' do
        get secret_share_path(id: 'foobar')

        expect(response).to have_http_status(:not_found)
      end
    end

    context 'when secret share has expired' do
      let(:moment) { create(:moment, :with_user, :with_expired_secret_share) }

      it 'returns not found' do
        get secret_share_path(id: moment.secret_share_identifier)

        expect(response).to have_http_status(:not_found)
      end
    end
  end

  describe 'owner view' do
    let(:user) { create(:user) }
    let(:cancel_form) { %(action="#{secret_share_path(id: moment.id)}") }
    let(:create_form) do
      %(action="#{secret_shares_path(moment: moment.id)}")
    end
    let(:badge) do
      %("share_link_info":"#{I18n.t('moments.secret_share.link_info')}")
    end

    before { sign_in user }

    context 'with an active secret share' do
      let!(:moment) do
        create(:moment, :with_secret_share, :with_published_at, user: user)
      end

      it 'offers to cancel the link' do
        get moment_path(moment)

        expect(response.body).to include(cancel_form)
        expect(response.body).not_to include(create_form)
      end

      it 'lists the moment as shared' do
        get moments_path

        expect(response.body).to include(badge)
      end
    end

    context 'with an expired secret share' do
      let!(:moment) do
        create(:moment, :with_expired_secret_share, :with_published_at,
               user: user)
      end

      it 'offers a new link instead of the expired one' do
        get moment_path(moment)

        expect(response.body).not_to include(moment.secret_share_identifier)
        expect(response.body).not_to include(cancel_form)
        expect(response.body).to include(create_form)
      end

      it 'does not list the moment as shared' do
        get moments_path

        expect(response.body).not_to include(badge)
      end
    end
  end

  describe 'DELETE' do
    let(:moment) { create(:moment, :with_user, :with_secret_share) }

    context 'signed in as creator of the moment' do
      before { sign_in moment.user }

      it 'deletes Secret Share Identifier' do
        delete secret_share_path(id: moment.id)

        expect(moment.reload.secret_share_identifier).to be_nil
      end
    end

    context 'signed in as another user' do
      let(:user) { create(:user) }

      before { sign_in user }

      it 'returns not found status' do
        delete secret_share_path(id: moment.id)

        expect(response).to have_http_status(:not_found)
      end
    end

    context 'not signed in' do
      it 'redirects to sign in page' do
        delete secret_share_path(id: moment.id)

        expect(response).to redirect_to new_user_session_path
      end

      it 'does not delete Secret Share Identifier' do
        delete secret_share_path(id: moment.id)

        expect(moment.reload.secret_share_identifier).not_to be_nil
      end
    end
  end
end
