# frozen_string_literal: true

describe 'Membership', type: :request do
  before { sign_in current_user }

  let(:current_user) { create(:user1) }

  describe '#create' do
    context 'new group member for existing group' do
      it 'adds new member' do
        # Arrange
        leader_user = create :user2
        create :allyships_accepted, user_id: current_user.id, ally_id: leader_user.id
        group_leader = create :group_member, user_id: leader_user.id, leader: true
        group = group_leader.group

        # Act
        post group_membership_path(group_id: group.id)

        # Assert
        expect(response).to redirect_to(group_path(group))
        expect(flash[:notice]).to eq(
          'You have joined this group.'
        )
      end
    end

    context 'when no member of the group is an accepted ally' do
      let(:leader_user) { create :user2 }
      let(:group) { create(:group_member, user_id: leader_user.id, leader: true).group }

      it 'does not add a member' do
        group

        expect { post group_membership_path(group_id: group.id) }
          .not_to change(GroupMember, :count)
        expect(response).to redirect_to(groups_path)
      end

      it 'does not add a member while the ally request is pending' do
        post add_allies_path, params: { ally_id: leader_user.id }
        post add_allies_path, params: { ally_id: leader_user.id }

        group

        expect { post group_membership_path(group_id: group.id) }
          .not_to change(GroupMember, :count)
      end
    end

    context 'when already a member' do
      it 'does not add a second membership' do
        group = create(:group_member, user_id: current_user.id).group

        expect { post group_membership_path(group_id: group.id) }
          .not_to change(GroupMember, :count)
        expect(response).to redirect_to(group_path(group))
      end
    end

    context 'new group member for non-existent group' do
      it "doesn't new member" do
        # Act
        post group_membership_path(group_id: 9000)

        # Assert
        expect(response).to redirect_to(groups_path)
        expect(flash[:alert]).to eq(
          "You cannot join a group that doesn't exist."
        )
      end
    end
  end

  describe '#kick' do
    context 'when current_user is a leader' do
      it 'can kick another group member out' do
        # Arrange
        group_leader = create :group_member, user_id: current_user.id, leader: true
        group = group_leader.group
        another_user = create :user2
        another_member = create :group_member, user_id: another_user.id, leader: false, group: group

        # Act
        delete kick_group_membership_path(group_id: group.id, member_id: another_user.id)

        # Assert
        expect(response).to redirect_to(groups_path)
        expect(flash[:notice]).to eq(
          "You have removed #{another_user.name} from #{group.name}"
        )
      end
    end

    context 'when the member has duplicate memberships' do
      it 'removes all of them' do
        group = create(:group_member, user_id: current_user.id, leader: true).group
        another_user = create :user2
        create_list :group_member, 2, user_id: another_user.id, leader: false, group: group

        delete kick_group_membership_path(group_id: group.id, member_id: another_user.id)

        expect(group.member?(another_user)).to be false
      end
    end

    context 'when current_user is not a leader' do
      it 'cannot kick another group member out' do
        # Arrange
        group_member = create :group_member, user_id: current_user.id, leader: false
        group = group_member.group
        another_user = create :user2
        another_member = create :group_member, user_id: another_user.id, leader: false, group: group

        # Act
        delete kick_group_membership_path(group_id: group.id, member_id: another_user.id)

        # Assert
        expect(response).to redirect_to(groups_path)
        expect(flash[:alert]).to eq(
          'You cannot remove a group member because you are not a leader.'
        )
      end
    end
  end

  describe '#leave' do
    context 'when current_user is not a member' do
      it 'redirects without claiming they left' do
        group = create(:group_member, user_id: create(:user2).id, leader: true).group

        delete group_membership_path(group_id: group.id)

        expect(response).to redirect_to(groups_path)
        expect(flash[:notice]).to be_nil
      end
    end

    context 'when current_user is not a leader' do
      it 'can leave group' do
        # Arrange
        leader_user = create :user2
        leader_member = create :group_member, user_id: leader_user.id, leader: true
        another_member = create :group_member, user_id: current_user.id, leader: false
        group = another_member.group

        # Act
        delete group_membership_path(group_id: group.id)

        # Assert
        expect(response).to redirect_to(groups_path)
        expect(flash[:notice]).to eq(
          "You have left #{group.name}"
        )
      end
    end

    context 'when current_user is a leader' do
      let(:group_member) { create :group_member, user_id: current_user.id, leader: true }

      it 'can leave the group when user is not the only leader' do
        # Arrange
        group = group_member.group
        another_user = create :user2
        another_member = create :group_member, user_id: another_user.id, leader: true, group: group

        # Act
        delete group_membership_path(group_id: group.id)

        # Assert
        expect(response).to redirect_to(groups_path)
        expect(flash[:notice]).to eq(
          "You have left #{group.name}"
        )
      end

      it 'cannot leave when the only leader has duplicate memberships' do
        group = group_member.group
        create :group_member, user_id: current_user.id, leader: true, group: group

        delete group_membership_path(group_id: group.id)

        expect(group.reload.leaders).to include(current_user)
      end

      it 'cannot leave the group when user is the only leader' do
        # Act
        delete group_membership_path(group_id: group_member.group.id)

        # Assert
        expect(response).to redirect_to(groups_path)
        expect(flash[:alert]).to eq(
          'You cannot leave the group, you are the only leader.'
        )
      end
    end
  end
end
