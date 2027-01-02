# frozen_string_literal: true

# Tells the browser to refetch notifications
class NotificationPush
  def self.perform(user_id)
    # No payload: the browser ignores it, and Pusher rejects anything over 10KB
    # Pusher[channel].trigger would swallow errors before they reach Sentry
    Pusher.trigger("private-#{user_id}", 'new_notification', {})
  rescue StandardError => e
    # A failed push must not interrupt the action that caused it
    Rails.logger.error("Push to user #{user_id} failed: #{e.message}")
    # Sentry is only installed in production
    Sentry.capture_exception(e) if defined?(Sentry)
  end
end
