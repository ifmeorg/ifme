# frozen_string_literal: true
# == Schema Information
#
# Table name: users
#
#  id                     :bigint           not null, primary key
#  email                  :string           default(""), not null
#  encrypted_password     :string           default(""), not null
#  reset_password_token   :string
#  reset_password_sent_at :datetime
#  remember_created_at    :datetime
#  sign_in_count          :integer          default(0), not null
#  current_sign_in_at     :datetime
#  last_sign_in_at        :datetime
#  current_sign_in_ip     :string
#  last_sign_in_ip        :string
#  created_at             :datetime
#  updated_at             :datetime
#  name                   :string
#  location               :string
#  timezone               :string
#  about                  :text
#  avatar                 :string
#  conditions             :text
#  token                  :string
#  uid                    :string
#  provider               :string
#  invitation_token       :string
#  invitation_created_at  :datetime
#  invitation_sent_at     :datetime
#  invitation_accepted_at :datetime
#  invitation_limit       :integer
#  invited_by_type        :string
#  invited_by_id          :integer
#  invitations_count      :integer          default(0)
#  comment_notify         :boolean
#  ally_notify            :boolean
#  group_notify           :boolean
#  meeting_notify         :boolean
#  locale                 :string
#  access_expires_at      :datetime
#  refresh_token          :string
#  banned                 :boolean          default(FALSE)
#  admin                  :boolean          default(FALSE)
#  third_party_avatar     :text
#  failed_attempts        :integer          default(0), not null
#  locked_at              :datetime
#  confirmation_token     :string
#  confirmed_at           :datetime
#  confirmation_sent_at   :datetime
#  unconfirmed_email      :string
#  session_token          :string
#  paused_at              :datetime
#

describe User do
  context 'with included modules' do
    it { expect(described_class.ancestors).to include AllyConcern }
  end

  context 'with constants' do
    let(:user_token_url) { 'https://accounts.google.com/o/oauth2/token' }

    it { expect(User::OAUTH_TOKEN_URL).to eq user_token_url }
  end

  context 'with relations' do
    it { is_expected.to have_many :allyships }
    it { is_expected.to have_many(:allies).through(:allyships) }
    it { is_expected.to have_many(:group_members) }
    it { is_expected.to have_many(:groups).through(:group_members) }
    it { is_expected.to have_many :meeting_members }
    it { is_expected.to have_many :medications }
    it { is_expected.to have_many :strategies }
    it { is_expected.to have_many :notifications }
    it { is_expected.to have_many :moods }
    it { is_expected.to have_many :moments }
    it { is_expected.to have_many :categories }
    it { is_expected.to have_many(:who5_check_ins).dependent(:destroy) }
    it { is_expected.to belong_to(:invited_by).optional }
  end

  describe 'destroying WHO-5 check-ins' do
    it 'deletes associated check-ins when the user is deleted' do
      user = create(:user1)
      create(:who5_check_in, user: user)

      expect { user.destroy }.to change(Who5CheckIn, :count).by(-1)
    end
  end

  context 'with validations' do
    let(:inclusion_array) do
      Rails.application.config.i18n.available_locales.map(&:to_s).push(nil)
    end

    it { is_expected.to validate_presence_of :name }
    it { is_expected.to validate_inclusion_of(:locale).in_array(inclusion_array) }
  end

  let(:current_time) { Time.zone.now }

  describe '#active_for_authentication?' do
    context 'has unbanned user' do
      let(:user) { create(:user) }

      it 'returns true' do
        expect(user.active_for_authentication?).to eq(true)
      end
    end

    context 'has banned user' do
      let(:user) { create(:user, banned: true) }

      it 'returns false' do
        expect(user.active_for_authentication?).to eq(false)
      end
    end
  end

  describe '#find_for_oauth' do
    let(:access_token) do
      double(
        info: double(email: 'some@user.com', name: 'some name'),
        provider: 'asdf',
        credentials: double(token: 'some token',
                            expires_at: current_time.to_i,
                            refresh_token: 'some refresh token'),
        uid: 'some uid'
      )
    end

    context 'an existing user' do
      let!(:user) { User.create(name: 'some name', email: 'some@user.com', password: 'asdfaS1!df') }

      it 'updates token information' do
        User.find_for_oauth(access_token)
        user.reload
        expect(user.provider).to eq('asdf')
        expect(user.token).to eq('some token')
        expect(user.refresh_token).to eq('some refresh token')
        expect(user.uid).to eq('some uid')
        expect(user.access_expires_at).to eq(Time.at(current_time.to_i).in_time_zone)
      end

      it 'returns a user' do
        expect(User.find_for_oauth(access_token)).to eq(user.reload)
      end
    end

    context 'a new user' do
      it 'creates a new user' do
        expect(User.where(email: 'some@user.com').first).to be_nil
        User.find_for_oauth(access_token)
        expect(User.where(email: 'some@user.com').first).to be_a_kind_of(User)
      end

      it 'returns a user' do
        expect(User.find_for_oauth(access_token)).to be_a_kind_of(User)
      end
    end
  end

  describe '#access_token' do
    let!(:user) do
      User.create(name: 'some name',
                  email: 'some@user.com',
                  password: 'asdfasdF!1',
                  token: 'some token')
    end

    context 'no expiration saved' do
      it 'updates the access token' do
        User.stub(:update_access_token) do
          'some new token'
        end
        user.access_expires_at = nil

        expect_any_instance_of(User).to receive(:update_access_token)
        user.access_token
      end
    end

    context 'an expired token' do
      before do
        user.access_expires_at = current_time - 600
      end

      it 'updates the access token' do
        User.stub(:update_access_token) do
          'some new token'
        end
        expect_any_instance_of(User).to receive(:update_access_token)
        user.access_token
      end
    end

    context 'a valid token' do
      before do
        user.access_expires_at = current_time + 600
      end

      it 'returns the current token' do
        expect_any_instance_of(User).not_to receive(:update_access_token)
        expect(user.access_token).to eq('some token')
      end
    end
  end

  describe '#available_groups' do
    it "returns the groups that allys belong to and the user doesn't" do
      user = create :user1
      user_groups = create_list :group_with_member, 2, user_id: user.id
      ally = create :user2
      create :allyships_accepted, user_id: user.id, ally_id: ally.id
      group_only_ally_belongs_to = create(:group_with_member, user_id: ally.id)
      group_both_belong_to = user_groups.first
      create :group_member, group_id: group_both_belong_to.id, user_id: ally.id

      result = user.available_groups('groups.created_at DESC')

      expect(result).to eq [group_only_ally_belongs_to]
    end
  end

  describe '#update_access_token' do
    let!(:user) do
      User.create(name: 'some name',
                  email: 'some@user.com',
                  password: 'asdfasdf',
                  token: 'some token')
    end

    request = {
      'refresh_token' => nil,
      'client_id' => ENV['GOOGLE_CLIENT_ID'],
      'client_secret' => ENV['GOOGLE_CLIENT_SECRET'],
      'grant_type' => 'refresh_token'
    }

    context 'when request is successful' do
      before do
        response = {
          'access_token': 'MTQ0NjJkZmQ5OTM2NDE1ZTZjNGZmZjI3',
          'token_type': 'bearer',
          'expires_in': 3600,
          'refresh_token': 'IwOGYzYTlmM2YxOTQ5MGE3YmNmMDFkNTVk',
          'scope': 'create'
        }.to_json

        Net::HTTP.stub(:post_form).with(URI.parse(User::OAUTH_TOKEN_URL), request) { double(body: response) }
      end

      it 'returns a new access token' do
        expect(user.update_access_token).to eq('MTQ0NjJkZmQ5OTM2NDE1ZTZjNGZmZjI3')
      end
    end

    context 'when request is unsuccessful' do
      before do
        response = {
          'error': 'invalid request',
          'error_description': 'Could not determine client ID from request.'
        }.to_json

        Net::HTTP.stub(:post_form).with(URI.parse(User::OAUTH_TOKEN_URL), request) { double(body: response) }
      end

      it 'raises a TypeError Exception' do
        expect { user.update_access_token }.to raise_error(TypeError)
      end
    end
  end

  context 'for new users' do
    it 'invalidates with blank password' do
      user_with_blank_password = build(:user, password: '')
      expect(user_with_blank_password.save).to be_falsey
    end

    it 'invalidates with passwords less than 8 characters' do
      user_with_short_password = build(:user, password: 'foobar')
      expect(user_with_short_password.save).to be_falsey
    end

    it 'validates with passwords containing 8 characters' do
      user_with_valid_password = build(:user, password: 'validpas')
      expect(user_with_valid_password.save).to be_truthy
    end
  end

  describe '#generate_data_request' do
    let(:user) { create(:user) }

    it 'creates a data request and generates the csv synchronously' do
      request_id = user.generate_data_request
      data_request = user.data_requests.find_by(request_id:)
      expect(data_request.status_id).to eq(Users::DataRequest::STATUS[:success])
      expect(data_request.file_data).to be_present
    end

    it 'returns the same request_id when an enqueued request already exists' do
      existing = create(:enqueued_data_request, user:)
      request_id = user.generate_data_request
      expect(request_id).to eq(existing.request_id)
    end

    it 'processes an existing enqueued request synchronously' do
      create(:enqueued_data_request, user:)
      user.generate_data_request
      expect(user.data_requests.where(status_id: Users::DataRequest::STATUS[:success]).count).to eq(1)
    end
  end

  describe '#delete_stale_data_file' do
    let(:user) { create(:user) }

    it 'does nothing when the user has fewer than 2 successful requests' do
      create(:successful_data_request, user:)
      expect { user.delete_stale_data_file }
        .not_to change { user.data_requests.reload.count }
    end

    it 'marks older successful requests as deleted and clears their file_data' do
      older = create(:successful_data_request, user:)
      older.update_column(:updated_at, 2.days.ago)
      newer = create(:successful_data_request, user:)

      user.delete_stale_data_file

      expect(older.reload.status_id).to eq(Users::DataRequest::STATUS[:deleted])
      expect(older.reload.file_data).to be_nil
      expect(newer.reload.status_id).to eq(Users::DataRequest::STATUS[:success])
    end
  end

  describe '#build_csv_data' do
    let(:user) { create(:user1) }

    it 'includes user info' do
      csv_data = user.build_csv_data
      expect(csv_data.first).to eq(['user_info'])
    end

    it 'includes comments on user moments' do
      moment = create(:moment, user_id: user.id)
      comment = create(:comment,
                        commentable_type: 'Moment',
                        commentable_id: moment.id,
                        comment_by: user.id)
      csv_data = user.build_csv_data.to_a.flatten
      expect(csv_data).to include('comment_info')
      expect(csv_data).to include(comment.comment)
    end

    it 'includes comments on user strategies' do
      strategy = create(:strategy, user_id: user.id)
      comment = create(:comment,
                        commentable_type: 'Strategy',
                        commentable_id: strategy.id,
                        comment_by: user.id)
      csv_data = user.build_csv_data.to_a.flatten
      expect(csv_data).to include('comment_info')
      expect(csv_data).to include(comment.comment)
    end

    it 'includes meetings and their comments for groups the user leads' do
      group = create(:group)
      create(:group_leader, user_id: user.id, group_id: group.id)
      meeting = create(:meeting, group_id: group.id)
      comment = create(:comment,
                        commentable_type: 'Meeting',
                        commentable_id: meeting.id,
                        comment_by: user.id)
      csv_data = user.build_csv_data.to_a.flatten
      expect(csv_data).to include('meeting_info')
      expect(csv_data).to include(meeting.name)
      expect(csv_data).to include(comment.comment)
    end

    it 'does not include meetings for groups the user is only a member of' do
      group = create(:group)
      create(:group_member, user_id: user.id, group_id: group.id)
      create(:meeting, group_id: group.id)
      csv_data = user.build_csv_data.to_a.flatten
      expect(csv_data).not_to include('meeting_info')
    end

    it 'includes who5 check-ins' do
      create(:who5_check_in, user_id: user.id)
      csv_data = user.build_csv_data.to_a.flatten
      expect(csv_data).to include('who5_check_in_info')
    end
  end
end
