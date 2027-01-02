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

class User < ApplicationRecord
  include AllyConcern

  OAUTH_TOKEN_URL = 'https://accounts.google.com/o/oauth2/token'

  USER_DATA_ATTRIBUTES = %w[
    id
    email
    sign_in_count
    current_sign_in_at
    last_sign_in_at
    current_sign_in_ip
    last_sign_in_ip
    created_at
    updated_at
    name
    location
    timezone
    about
    conditions
    uid
    provider
    comment_notify
    ally_notify
    group_notify
    meeting_notify
    locale
    banned
    admin
  ].map!(&:freeze).freeze

  # Include default devise modules. Others available are:
  # :confirmable, :lockable, :timeoutable and :omniauthable
  devise :invitable, :database_authenticatable, :registerable, :uid, :lockable,
         :recoverable, :rememberable, :trackable, :validatable, :omniauthable,
         :confirmable, :timeoutable, omniauth_providers: %i[google_oauth2 facebook]
  # https://github.com/michaelbanfield/devise-pwned_password#disabling-in-test-environments
  # TODO: reenable if we disable real network requests & stub them with Webmock
  # https://github.com/bblimke/webmock
  devise :pwned_password unless Rails.env.test?

  mount_uploader :avatar, AvatarUploader

  has_many :allyships
  has_many :allies, through: :allyships
  has_many :group_members
  has_many :groups, through: :group_members
  has_many :meeting_members
  has_many :medications
  has_many :strategies
  has_many :notifications
  has_many :moods
  has_many :moments
  has_many :categories
  has_many :who5_check_ins, dependent: :destroy
  has_many :care_plan_contacts
  has_many :moment_templates
  has_many :data_requests, class_name: 'Users::DataRequest'
  belongs_to :invited_by, class_name: 'User', optional: true

  after_initialize :set_defaults, unless: :persisted?
  before_save :remove_leading_trailing_whitespace

  validates :name, presence: true
  validates :locale, inclusion: {
    in: Rails.application.config.i18n.available_locales.map(&:to_s).push(nil)
  }

  def authenticatable_salt
    return super unless session_token

    "#{super}#{session_token}"
  end

  def invalidate_all_sessions!
    update_attribute(:session_token, SecureRandom.hex)
  end

  def active_for_authentication?
    super && !banned
  end

  # A paused account keeps all of its data but is hidden from other people.
  # Unlike a banned user, a paused user can still sign in, to resume.
  def paused?
    paused_at.present?
  end

  def notifiable?
    !banned && !paused?
  end

  def pause!
    return if paused?

    transaction do
      # Pending ally requests are cancelled. Accepted allies are kept.
      allyships.where.not(status: ALLY_STATUS[:accepted]).destroy_all
      update_columns(paused_at: Time.zone.now)
    end
  end

  def resume!
    update_columns(paused_at: nil)
  end

  def self.find_for_oauth(auth)
    user = find_or_initialize_by(email: auth.info.email)
    user.name ||= auth.info.name
    user.password ||= Devise.friendly_token[0, 20]
    update_access_token_fields(user:, access_token: auth)
    user
  end

  def self.from_omniauth(auth)
    where(provider: auth.provider,
          uid: auth.provider + auth.uid).first_or_create do |user|
      UserBuilder::Builder.build(user:, auth:)
    end
  end

  def access_token
    access_token_expired? ? update_access_token : token
  end

  def oauth_enabled?
    token.present?
  end

  def remove_leading_trailing_whitespace
    @email&.strip!
    @name&.strip!
  end

  def set_defaults
    @comment_notify.nil? && @comment_notify = true
    @ally_notify.nil? && @comment_notify = true
    @group_notify.nil? && @comment_notify = true
    @meeting_notify.nil? && @comment_notify = true
  end

  def update_access_token
    params = { 'refresh_token' => refresh_token,
               'client_id' => ENV.fetch('GOOGLE_CLIENT_ID', nil),
               'client_secret' => ENV.fetch('GOOGLE_CLIENT_SECRET', nil),
               'grant_type' => 'refresh_token' }
    response = Net::HTTP.post_form(URI.parse(OAUTH_TOKEN_URL), params)
    decoded_response = JSON.parse(response.body)
    new_expiration_time = Time.zone.now + decoded_response['expires_in']
    new_access_token = decoded_response['access_token']
    update(token: new_access_token, access_expires_at: new_expiration_time)
    new_access_token
  end

  def build_csv_data(&)
    return to_enum(:build_csv_data) unless block_given?

    yield ['user_info']
    yield USER_DATA_ATTRIBUTES
    yield USER_DATA_ATTRIBUTES.map { |attribute| send(attribute.to_sym) }
    Group.build_csv_rows(groups, &)
    GroupMember.build_csv_rows(group_members, &)
    Category.build_csv_rows(categories, &)
    Medication.build_csv_rows(medications, &)
    Strategy.build_csv_rows(strategies, &)
    Moment.build_csv_rows(moments, &)
    Notification.build_csv_rows(notifications, &)
    Mood.build_csv_rows(moods, &)
    Who5CheckIn.build_csv_rows(who5_check_ins, &)
    CarePlanContact.build_csv_rows(care_plan_contacts, &)
    Allyship.build_csv_rows(allyships, &)
    MeetingMember.build_csv_rows(meeting_members, &)
    build_comment_csv_data(&)
    build_led_group_meeting_csv_data(&)
  end

  def generate_data_request
    data_request = nil
    ActiveRecord::Base.transaction do
      lock!
      data_request = data_requests
                     .where(status_id: Users::DataRequest::STATUS[:enqueued])
                     .first_or_initialize
      if data_request.request_id.blank?
        data_request.request_id = SecureRandom.uuid
        data_request.save!
      end
    end
    data_request.create_csv if data_request.status_id == Users::DataRequest::STATUS[:enqueued]
    data_request.request_id
  end

  def delete_stale_data_file
    successful_data_requests = data_requests
                               .where(
                                 status_id: Users::DataRequest::STATUS[:success]
                               )
                               .order('updated_at desc')
    return if successful_data_requests.count < 2

    ActiveRecord::Base.transaction do
      stale_data_requests = successful_data_requests.where.not(
        id: successful_data_requests.first
      )
      stale_data_requests.each do |dr|
        dr.update!(status_id: Users::DataRequest::STATUS[:deleted], file_data: nil)
      end
    end
  end

  private_class_method def self.update_access_token_fields(user:, access_token:)
    attrs = {
      provider: access_token.provider,
      token: access_token.credentials.token,
      uid: access_token.uid,
      access_expires_at: Time.zone.at(access_token.credentials.expires_at)
    }
    # Google only returns a refresh_token on first consent; preserve the
    # existing one on later logins instead of overwriting it with nil.
    if access_token.credentials.refresh_token.present?
      attrs[:refresh_token] = access_token.credentials.refresh_token
    end
    user.update!(attrs)
  end

  protected

  # Paused accounts still get these, as they must sign in to resume
  def send_devise_notification(notification, *args)
    super unless banned
  end

  private

  def build_comment_csv_data(&)
    moment_ids = Moment.where(user_id: id).pluck(:id)
    strategy_ids = Strategy.where(user_id: id).pluck(:id)
    Comment.build_csv_rows(
      Comment.where(commentable_type: 'Moment', commentable_id: moment_ids), &
    )
    Comment.build_csv_rows(
      Comment.where(commentable_type: 'Strategy', commentable_id: strategy_ids), &
    )
  end

  def build_led_group_meeting_csv_data(&)
    leader_group_ids = GroupMember.where(user_id: id, leader: true).pluck(:group_id)
    return if leader_group_ids.empty?

    leader_meetings = Meeting.where(group_id: leader_group_ids)
    Meeting.build_csv_rows(leader_meetings, &)
    Comment.build_csv_rows(
      Comment.where(commentable_type: 'Meeting', commentable_id: leader_meetings.pluck(:id)), &
    )
  end

  def oauth_provided?
    provider.present? || token.present?
  end

  def access_token_expired?
    !access_expires_at || Time.zone.now > access_expires_at
  end

  def confirmation_required?
    return false if oauth_provided?

    super
  end
end
