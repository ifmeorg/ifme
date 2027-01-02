# frozen_string_literal: true

describe "Meetings", type: :request do
  describe 'without being logged in' do
    # TODO: implement session controller
    # it_behaves_like 'LoggedOut'
    describe 'GET' do
      %w[join leave].each do |action|
        it "#{action} redirects to login" do
          get send("#{action}_meetings_path")
          expect(response).to redirect_to('/users/sign_in')
        end
      end
    end

    describe 'GET #show' do
      context 'when the user is not logged in' do
        before { post(meetings_path) }
        it_behaves_like(:with_no_logged_in_user)
      end

      context 'when the user is logged in' do
        let(:user) { create(:user) }
        before { sign_in user }

        context 'when meeting is found' do
          let!(:meeting) { create(:meeting) }

          context 'when user has joined the meeting' do
            before do
              create(:meeting_member, user: user, meeting: meeting)
            end

            it 'renders #show' do
              get(meeting_path(meeting))
              expect(response).to render_template(:show)
            end

            it 'list comments' do
              expect_any_instance_of(
                Meeting
              ).to receive(:comments).and_call_original

              get(meeting_path(meeting))
            end
          end

          context 'when user has not joined the meeting' do
            context "and user is a member of meeting's group" do
              before do
                create(:group_member, user: user, group: meeting.group)
              end

              it 'renders #show' do
                get(meeting_path(meeting))
                expect(response).to render_template(:show)
              end

              it 'does not list comments' do
                expect_any_instance_of(Meeting).not_to receive(:comments)
                get(meeting_path(meeting))
              end
            end

            context "and user is not a member of meeting's group" do
              it 'redirects to groups page' do
                get(meeting_path(meeting))
                expect(response).to redirect_to groups_path
              end
            end
          end
        end

        context 'when meeting is not found' do
          it 'redirecs to groups page' do
            get(meeting_path('inexistent_id'))
            expect(response).to redirect_to groups_path
          end
        end
      end

      context 'when user is logged out' do
        before { get(meeting_path('any_id')) }
        it_behaves_like :with_no_logged_in_user
      end
    end
  end

  describe 'GET #new' do
    let!(:user) { create(:user) }
    let!(:group_member) do
      create(:group_member, id: 1, user: user, leader: true)
    end

    context 'when the user is not logged in' do
      before do
        get(new_meeting_path, params: { group_id: group_member.group_id })
      end

      it { expect(response).to redirect_to new_user_session_path }
    end

    context 'when the user is logged in' do
      let(:user) { create(:user1) }
      before { sign_in user }

      context 'user is the group leader' do
        before do
          get(new_meeting_path, params: { group_id: group_member.group_id })
        end

        it { expect(response).to have_http_status(:ok) }
      end

      context 'user is not the leader' do
        before do
          group_member.update!(leader: false)
          get(new_meeting_path, params: { group_id: group_member.group_id })
        end

        it { expect(response).to redirect_to group_path(group_member.group_id) }
      end
    end
  end

  describe 'GET #edit' do
    let!(:user) { create(:user, id: 1) }
    let(:meeting) { create(:meeting, id: 1) }
    let!(:group_member) { create(:group_member, group_id: meeting.group_id, id: 1, user: user, leader: true) }
    let(:meeting_member) { create(:meeting_member, user: user, meeting: meeting) }

    context 'when the user is not logged in' do
      before do
        get edit_meeting_path(meeting.id)
      end

      it_behaves_like :with_no_logged_in_user
    end

    context 'when the user is logged in' do
      let(:user) { create(:user1) }
      before { sign_in user }

      context 'user is the group leader' do
        before do
          get edit_meeting_path(meeting.id)
        end
        it { expect(response).to have_http_status(:ok) }
      end

      context 'user is not the group leader' do
        before do
          group_member.update!(leader: false)
          get edit_meeting_path(meeting.id)
        end

        it { expect(response).to redirect_to group_path(group_member.group_id) }
      end
    end
  end

  describe 'POST #create' do
    context 'when the user is not logged in' do
      before { post(meetings_path) }
      it_behaves_like(:with_no_logged_in_user)
    end

    context 'when the user is logged in' do
      let(:user) { create(:user1) }
      before { sign_in user }

      let(:user) { create(:user) }
      let(:group) do
        create(:group_with_member, user_id: user.id, leader: is_leader)
      end

      context 'and is not the group leader' do
        let(:is_leader) { false }

        it 'redirects to group page' do
          post(meetings_path, params: { meeting: { group_id: group.id } })
          expect(response).to redirect_to group_path(group.id)
        end
      end

      context 'and is the group leader' do
        let(:is_leader) { true }

        context 'and meeting parameters are valid' do
          let(:params) do
            { meeting: build(:meeting, group: group).attributes }
          end

          it 'creates a meeting' do
            expect do
              post(meetings_path, params: params)
            end.to change { group.meetings.count }.from(0).to(1)
          end

          it 'set current user as meeting leader' do
            post(meetings_path, params: params)
            meeting = group.meetings.first

            expect(meeting.led_by?(user)).to eq(true)
          end

          it 'notifies group members' do
            expect(MeetingNotificationsService).to receive(:handle_members)
            post(meetings_path, params: params)
          end

          it 'redirecs to group page' do
            post(meetings_path, params: params)
            expect(response).to redirect_to group_path(group.id)
          end
        end

        context 'and meeting parameters are invalid' do
          let(:params) { { meeting: { group_id: group.id } } }

          it 'does not save the meeting' do
            expect do
              post(meetings_path, params: params)
            end.to_not change { group.meetings.count }
          end

          it 'renders #new' do
            post(meetings_path, params: params)
            expect(response).to render_template(:new)
          end
        end
      end
    end
  end

  describe 'PATCH/PUT #update' do
    let(:user) { create(:user) }
    before { sign_in user }

    context 'when meeting is found' do
      let!(:meeting) { create(:meeting) }
      let!(:group_membership) { create(:group_member, group: meeting.group, user: user, leader: true) }

      context 'and parameters are valid' do
        let(:params) do
          { meeting: { name: 'new_name' } }
        end

        it 'updates meeting' do
          expect do
            patch(meeting_path(meeting.id), params: params)
          end.to change { meeting.reload.name }.to('new_name')
        end

        it 'notifies meeting members' do
          expect(MeetingNotificationsService).to receive(:handle_members)
          patch(meeting_path(meeting.id), params: params)
        end

        it 'redirects to meeting page' do
          patch(meeting_path(meeting.id), params: params)
          expect(response).to redirect_to meeting_path(meeting.reload.slug)
        end
      end

      context 'and parameters are invalid' do
        let(:params) do
          { id: meeting.id, meeting: { name: '' } }
        end

        it 'renders #edit' do
          patch(meeting_path(meeting.id), params: params)
          expect(response).to render_template(:edit)
        end
      end
    end

    context 'when a leader sends another group id' do
      it 'does not move the meeting' do
        leader = create(:user2, email: 'mover@example.com')
        meeting = create(:meeting)
        create(:group_member, group: meeting.group, user: leader, leader: true)
        other_group = create(:group, name: 'other group')
        sign_in leader

        patch meeting_path(meeting.id), params: { meeting: { group_id: other_group.id } }

        expect(meeting.reload.group_id).not_to eq(other_group.id)
      end
    end

    context 'when meeting is not found' do
      it 'redirecs to groups page' do
        patch(meeting_path('inexistent_id'), params: { id: 'inexistent_id' })
        expect(response).to redirect_to groups_path
      end
    end
  end

  describe 'POST google_calendar_event' do
    it 'does not upload a meeting the user has not joined' do
      sign_in create(:user_oauth)
      expect(CalendarUploader).not_to receive(:new)

      post meeting_google_calendar_event_path(meeting_id: create(:meeting).id)

      expect(response).to redirect_to(groups_path)
    end
  end

  describe 'GET #show with comments from others' do
    it 'renders for the leader and for other members' do
      leader = create(:user1)
      member = create(:user2, email: 'commenter@example.com')
      meeting = create(:meeting)
      { leader => true, member => false }.each do |person, is_leader|
        create(:group_member, group: meeting.group, user: person, leader: is_leader)
        create(:meeting_member, meeting: meeting, user: person, leader: is_leader)
      end
      [leader, member].each do |person|
        Comment.create!(commentable_type: 'Meeting', commentable_id: meeting.id, comment_by: person.id,
                        comment: "note from #{person.id}", visibility: 'all')
      end

      [leader, member].each do |viewer|
        sign_in viewer
        get meeting_path(meeting.id)

        expect(response).to have_http_status(:ok)
        expect(response.body).to include("note from #{leader.id}", "note from #{member.id}")
      end
    end
  end

  describe 'private comments on a meeting' do
    let(:author) { create(:user1) }
    let(:reader) { create(:user2, email: 'reader@example.com') }
    let(:meeting) { create(:meeting) }
    let(:params) do
      { commentable_type: 'Meeting', commentable_id: meeting.id, comment: 'aimed note',
        visibility: 'private', viewers: reader.id }
    end

    before do
      [author, reader].each do |person|
        create(:group_member, group: meeting.group, user: person)
        create(:meeting_member, meeting: meeting, user: person)
      end
    end

    it 'saves a new one as visible to everyone' do
      sign_in author

      post comments_path, params: { comment: params }

      expect(response).to have_http_status(:ok)
      expect(Comment.last).to have_attributes(visibility: 'all', viewers: [])
    end

    it 'renders the page when one is already stored' do
      Comment.create!(params.merge(comment_by: author.id, viewers: [reader.id]))

      [author, reader].each do |person|
        sign_in person
        get meeting_path(meeting.id)

        expect(response).to have_http_status(:ok)
      end
    end
  end

  describe 'GET #join' do
    let(:user) { create(:user) }
    before { sign_in user }

    context 'when meeting is found' do
      let!(:meeting) { create(:meeting) }
      let!(:group_membership) { create(:group_member, group: meeting.group, user: user) }

      it 'notifies the meeting leader and redirects to the meeting' do
        meeting.update!(maxmembers: 0)
        leader = create(:user2, email: 'join_leader@example.com')
        create(:meeting_member, meeting: meeting, user: leader, leader: true)

        get(join_meetings_path, params: { meeting_id: meeting.id })

        expect(response).to redirect_to(meeting_path(meeting.id))
        expect(Notification.where(user_id: leader.id, uniqueid: "join_meeting_#{user.id}")).to exist
      end

      it 'does not add user to a full meeting' do
        meeting.update!(maxmembers: 1)
        create(:meeting_member, meeting: meeting, user: create(:user2, email: 'first@example.com'))

        expect { get(join_meetings_path, params: { meeting_id: meeting.id }) }
          .not_to change(MeetingMember, :count)
        expect(response).to redirect_to(group_path(meeting.group_id))
      end

      it 'adds user when there is no maximum' do
        meeting.update!(maxmembers: 0)
        create(:meeting_member, meeting: meeting, user: create(:user2, email: 'first@example.com'))

        expect { get(join_meetings_path, params: { meeting_id: meeting.id }) }
          .to change(MeetingMember, :count).by(1)
      end

      it 'adds user to meeting members' do
        expect do
          get(join_meetings_path, params: { meeting_id: meeting.id })
        end.to change { meeting.members.first }.from(nil).to(user)
      end

      it 'notifies meeting members' do
        expect(MeetingNotificationsService).to receive(:handle_members)
        get(join_meetings_path, params: { meeting_id: meeting.id })
      end

      it 'redirects to meeting page' do
        get(join_meetings_path, params: { meeting_id: meeting.id })
        expect(response).to redirect_to meeting_path(meeting.id)
      end

      context 'and user has already joined' do
        it 'redirects to group page' do
          create(:meeting_member, meeting: meeting, user: user)

          get(join_meetings_path, params: { meeting_id: meeting.id })
          expect(response).to redirect_to group_path(meeting.group.id)
        end
      end
    end
  end

  describe 'GET #leave' do
    let(:user) { create(:user) }
    before { sign_in user }

    context 'when meeting is found' do
      let!(:meeting) { create(:meeting) }
      let!(:meeting_member) do
        create(:meeting_member, meeting: meeting, user: user)
      end

      it 'removes user from meeting' do
        expect do
          get(leave_meetings_path, params: { meeting_id: meeting.id })
        end.to change { meeting.members.count }.from(1).to(0)
      end

      it 'redirects to group page' do
        get(leave_meetings_path, params: { meeting_id: meeting.id })
        expect(response).to redirect_to group_path(meeting.group.id)
      end

      context 'when user is the only leader' do
        before { meeting_member.update_column(:leader, true) }

        it 'redirects to group page' do
          get(leave_meetings_path, params: { meeting_id: meeting.id })
          expect(response).to redirect_to group_path(meeting.group.id)
        end

        it 'does not removes user' do
          expect do
            get(leave_meetings_path, params: { meeting_id: meeting.id })
          end.not_to change { meeting.members.count }
        end
      end
    end
  end

  describe 'DELETE #destroy' do
    let(:user) { create(:user) }
    before { sign_in user }

    context 'when meeting is found' do
      let!(:meeting) { create(:meeting, group: group) }
      let!(:meeting_member) do
        create(:meeting_member, meeting: meeting, user: user)
      end
      let(:group) do
        create(:group_with_member, user_id: user.id, leader: is_leader)
      end

      context 'and user is not the meeting group leader' do
        let(:is_leader) { false }

        it 'redirects to group page' do
          delete(meeting_path(meeting.id))
          expect(response).to redirect_to group_path(meeting.group.id)
        end
      end

      context 'and user is the meeting group leader' do
        let(:is_leader) { true }

        it 'notifies meeting members' do
          expect(MeetingNotificationsService).to receive(:handle_members)
          delete(meeting_path(meeting.id))
        end

        it 'removes meeting members' do
          expect do
            delete(meeting_path(meeting.id))
          end.to change { meeting.members.count }.from(1).to(0)
        end

        it 'destroys meeting' do
          expect do
            delete(meeting_path(meeting.id))
          end.to change { Meeting.count }.by(-1)
        end

        it 'redirects to group page' do
          delete(meeting_path(meeting.id))
          expect(response).to redirect_to group_path(meeting.group.id)
        end
      end
    end

    context 'when meeting is not found' do
      it 'redirecs to groups page' do
        delete(meeting_path('inexistent_id'))
        expect(response).to redirect_to groups_path
      end
    end
  end
end
