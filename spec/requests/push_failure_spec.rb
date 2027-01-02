# frozen_string_literal: true

describe 'A failed push notification', type: :request do
  let(:user) { create(:user1) }
  let(:ally) { create(:user2) }
  let(:group) { create(:group) }

  before do
    make_mutual_allies(user, ally)
    sign_in user
    allow(Pusher).to receive(:trigger)
      .and_raise(Pusher::Error, 'Payload Too Large > 10KB')
    stub_const('Sentry', spy('Sentry'))
  end

  def expect_the_email_and_a_report
    expect(ActionMailer::Base.deliveries.map(&:to)).to eq([[ally.email]])
    expect(Sentry).to have_received(:capture_exception).with(Pusher::Error)
  end

  it 'does not stop a comment or its email' do
    moment = create(:moment, :with_published_at, user: ally, viewers: [user.id])

    post comments_path, params: { comment: {
      commentable_type: 'Moment', commentable_id: moment.id,
      comment: 'hi', visibility: 'all'
    } }

    expect(response).to have_http_status(:ok)
    expect_the_email_and_a_report
  end

  it 'does not stop a meeting or its email' do
    create(:group_member, group:, user:, leader: true)
    create(:group_member, group:, user: ally, leader: false)

    post meetings_path, params: { meeting: attributes_for(:meeting)
      .merge(group_id: group.id) }

    expect(response).to redirect_to(group_path(group.id))
    expect_the_email_and_a_report
  end

  it 'does not need Sentry to be installed' do
    hide_const('Sentry')

    expect { NotificationPush.perform(ally.id) }.not_to raise_error
  end

  it 'does not stop a group notice' do
    GroupNotifier.new(group, 'new_group', user).send_notifications_to([ally])

    expect_the_email_and_a_report
  end

  it 'does not stop an ally notice' do
    Allyships::AllianceNotifier.perform(
      ally_id: ally.id, current_user: user, pusher_type: 'new_ally_request'
    )

    expect_the_email_and_a_report
  end
end
