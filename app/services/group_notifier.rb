# frozen_string_literal: true

class GroupNotifier
  def initialize(group, type, current_user)
    @group = group
    @type = type
    @current_user = current_user
  end

  def send_notifications_to(recipients)
    recipients.select(&:notifiable?).each do |recipient|
      create_notification(recipient)
      NotificationPush.perform(recipient.id)
      send_email_notification(recipient)
    end
  end

  private

  def send_email_notification(recipient)
    NotificationMailer.notification_email(recipient.id, data).deliver_now
  end

  def create_notification(recipient)
    Notification.create(
      user_id: recipient.id,
      uniqueid:,
      data:
    )
  end

  def data
    {
      user: @current_user.name,
      user_id: @current_user.id,
      group_id: @group.id,
      group: @group.name,
      type: @type,
      uniqueid:
    }.to_json
  end

  def uniqueid
    "#{@type}_#{@current_user.id}"
  end
end
