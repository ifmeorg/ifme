# frozen_string_literal: true

describe 'Groups', type: :request do
  let(:user) { create(:user1) }

  describe 'GET #index' do
    context 'when user is signed in' do
      before { sign_in user }

      it 'renders page with groups that the user belongs to' do
        group = create :group_with_member, user_id: user.id, name: 'group one'
        other_user = create(:user2)
        other_group = create :group_with_member,
                             user_id: other_user.id,
                             name: 'group two'

        get groups_url

        expect(response).to be_successful
        expect(response.body).to include(group.name)
        expect(response.body).not_to include(other_group.name)
      end
    end

    context "when user isn't signed in" do
      it 'redirects to the sign in page' do
        get groups_url

        expect(response).to redirect_to(new_user_session_path)
      end
    end
  end

  describe 'GET #show' do
    context 'when user is signed in' do
      before { sign_in user }

      context 'when the group exists' do
        let(:group) { create :group, name: 'test group name' }

        context 'when an accepted ally is a member of the group' do
          it 'renders page with group' do
            ally = create :user2
            create :allyships_accepted, user_id: user.id, ally_id: ally.id
            create :group_member, user_id: ally.id, group: group

            get group_path(id: group.id)

            expect(response).to have_http_status(:success)
            expect(response.body).to include(group.name)
          end
        end

        context 'when no member of the group is an accepted ally' do
          it 'redirects to the index without showing the group' do
            create :group_member, user_id: create(:user2).id, group: group

            get group_path(id: group.id)

            expect(response).to redirect_to(groups_path)
            expect(response.body).not_to include(group.description)
          end
        end

        context 'when user is member of the group' do
          it "renders page with group's meetings" do
            group = create :group_with_member, user_id: user.id
            meeting = create :meeting, group_id: group.id, name: 'test meeting'

            get group_path(id: group.id)

            expect(response.body).to include(meeting.name)
          end
        end
      end

      context "when group doesn't exist" do
        it 'redirects to the index' do
          get group_path(id: 999)

          expect(response).to redirect_to(groups_path)
        end
      end
    end

    context "when user isn't signed in" do
      it 'redirects to sign in' do
        get group_path(id: 999)

        expect(response).to redirect_to(new_user_session_path)
      end
    end
  end

  describe 'GET #edit' do
    before { sign_in user }

    it 'redirects to groups path when current_user is not a leader' do
      group = create :group

      get edit_group_path(id: group.id)

      flash_message = 'You must be a leader of a group in order to edit it'
      expect(flash[:error]).to eq(flash_message)
      expect(response).to redirect_to(groups_path)
    end

    it 'renders page successfully when user is a leader' do
      group_leader = create :group_member, user_id: user.id, leader: true

      get edit_group_path(id: group_leader.group.id)

      expect(response).to have_http_status(:success)
    end
  end

  describe 'PUT #update' do
    before { sign_in user }

    context 'when user is a leader' do
      it 'updates leader' do
        group_member = create :group_member, user: user, leader: true
        group = group_member.group
        other_user = create :user
        non_leader = create :group_member, group: group, leader: false, user: other_user

        put group_path(group), params: { group: { leader: [other_user.id] } }

        non_leader.reload
        expect(non_leader.leader).to be true
        expect(response).to redirect_to(groups_path)
      end

      it 'returns error response if there is an empty name or description' do
        group_member = create :group_member, user: user, leader: true
        group = group_member.group
        params = { group: { name: nil, description: nil }, format: 'json' }

        put group_path(group), params: params

        expect(response).to have_http_status(:unprocessable_entity)
        json = JSON.parse(response.body)
        expect(json['name']).to eq(["can't be blank"])
        expect(json['description']).to eq(["can't be blank"])
      end
    end

    context 'when user is not a leader' do
      it 'redirects without updating the group' do
        group = create :group
        original_name = group.name

        put group_path(group), params: { group: { name: 'Hacked Name' } }

        expect(group.reload.name).to eq(original_name)
        expect(response).to redirect_to(groups_path)
      end
    end
  end

  describe 'POST #create' do
    before { sign_in user }

    it 'creates a new group and assigns the leader' do
      test_name = 'Test Name'
      test_description = 'This is a test description.'
      params = { group: { name: test_name, description: test_description } }

      post groups_path, params: params

      expect(response).to have_http_status(:redirect)

      created_group = Group.last
      expect(created_group.name).to eq(test_name)
      expect(created_group.description).to eq(test_description)

      member = created_group.group_members.first
      expect(member.user_id).to eq(user.id)
      expect(member.leader).to eq(true)
    end

    it 'returns error response if params are missing' do
      params = { group: { name: nil, description: nil }, format: 'json' }

      post groups_path, params: params

      expect(response).to have_http_status(:unprocessable_entity)

      json = JSON.parse(response.body)
      expect(json['name']).to eq(["can't be blank"])
      expect(json['description']).to eq(["can't be blank"])
    end
  end

  describe 'DELETE #destroy' do
    before { sign_in user }

    context 'when user is a leader' do
      it 'deletes the group' do
        group_member = create :group_member, user: user, leader: true
        group = group_member.group

        delete group_path(group)

        expect(response).to have_http_status(:redirect)
        expect(Group.find_by(id: group.id)).to be_nil
      end
    end

    context 'when user is not a leader' do
      it 'redirects without deleting the group' do
        group = create :group

        delete group_path(group)

        expect(Group.find_by(id: group.id)).not_to be_nil
        expect(response).to redirect_to(groups_path)
      end
    end
  end
end
