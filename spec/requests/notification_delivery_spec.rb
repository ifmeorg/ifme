# frozen_string_literal: true

describe 'Notification email delivery', type: :request do
  let(:user) { create(:user1) }
  let(:ally) { create(:user2) }
  let(:group) { create(:group) }

  before do
    make_mutual_allies(user, ally)
    sign_in user
    allow_any_instance_of(Mail::Message)
      .to receive(:deliver).and_raise(Net::SMTPFatalError, 'mail is down')
  end

  def expect_the_mail_error_only_in_the_job
    expect(ActionMailer::MailDeliveryJob).to have_been_enqueued
    expect { perform_enqueued_jobs }.to raise_error(Net::SMTPFatalError)
  end

  it 'keeps email contents out of the job log' do
    log = StringIO.new
    allow(ActiveJob::Base).to receive(:logger)
      .and_return(ActiveSupport::Logger.new(log))

    NotificationMailer.notification_email(ally.id, 'private words')
                      .deliver_later

    expect(log.string).to include('Enqueued')
    expect(log.string).not_to include('private words')
  end

  it 'does not fail posting a comment' do
    moment = create(:moment, :with_published_at, user: ally, viewers: [user.id])

    post comments_path, params: { comment: {
      commentable_type: 'Moment', commentable_id: moment.id,
      comment: 'hi', visibility: 'all'
    } }

    expect(response).to have_http_status(:ok)
    expect_the_mail_error_only_in_the_job
  end

  it 'does not fail creating a meeting' do
    create(:group_member, group:, user:, leader: true)
    create(:group_member, group:, user: ally, leader: false)

    post meetings_path, params: { meeting: attributes_for(:meeting)
      .merge(group_id: group.id) }

    expect(response).to redirect_to(group_path(group.id))
    expect_the_mail_error_only_in_the_job
  end
end
