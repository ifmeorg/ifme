# frozen_string_literal: true

describe 'Notifications to accounts' do
  let(:sender) { create(:user1) }
  let(:recipient) { create(:user2) }
  let(:group) { create(:group) }
  let(:meeting) { create(:meeting, group:) }
  let(:moment) do
    create(:moment, :with_published_at, user: recipient, viewers: [sender.id])
  end

  def notify_every_way
    GroupNotifier.new(group, 'new_group', sender)
                 .send_notifications_to([recipient])
    MeetingNotificationsService.handle_members(
      current_user: sender, meeting:, type: 'new_meeting',
      members: [recipient]
    )
    Allyships::AllianceNotifier.perform(
      ally_id: recipient.id, current_user: sender,
      pusher_type: 'new_ally_request'
    )
    comment_on(moment)
    comment_on(meeting)
  end

  def comment_on(record)
    # Skips validation, which already blocks comments on paused stories
    comment = build(:comment, commentable_type: record.class.name,
                              commentable_id: record.id, comment_by: sender.id,
                              visibility: 'all')
    comment.save!(validate: false)
    comment.notify_of_creation!(sender)
  end

  def send_report_emails
    ReportMailer.reported_email(recipient, sender).deliver_now
    ReportMailer.reportee_email(recipient).deliver_now
  end

  def received
    [Notification.where(user_id: recipient.id).count,
     ActionMailer::Base.deliveries.count { |m| m.to == [recipient.email] }]
  end

  before do
    create(:meeting_member, meeting:, user: recipient)
    allow(Pusher).to receive(:[]).and_return(double(trigger: true))
  end

  { 'banned' => { banned: true },
    'paused' => { paused_at: Time.zone.now } }.each do |state, attributes|
    it "sends nothing while #{state}, and resumes on re-activation" do
      recipient.update!(attributes)
      notify_every_way
      send_report_emails

      expect(received).to eq([0, 0])

      recipient.update!(banned: false, paused_at: nil)
      notify_every_way
      send_report_emails

      expect(received).to eq([5, 7])
    end
  end

  it 'sends a banned account no sign-in emails' do
    recipient.update!(banned: true)

    expect { recipient.send_reset_password_instructions }
      .not_to change { ActionMailer::Base.deliveries.count }
  end

  it 'lets a paused account reset its password to resume' do
    recipient.pause!

    expect { recipient.send_reset_password_instructions }
      .to change { ActionMailer::Base.deliveries.count }.by(1)
  end
end
