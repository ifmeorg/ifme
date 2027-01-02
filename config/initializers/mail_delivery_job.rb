# frozen_string_literal: true

# Job arguments hold comment text and names, so keep them out of the logs
Rails.application.config.to_prepare do
  ActionMailer::MailDeliveryJob.log_arguments = false
end
