# frozen_string_literal: true

class PusherController < ApplicationController
  # stop rails CSRF protection for this action
  protect_from_forgery except: :auth

  # POST /pusher/auth
  # @argument channel_name [String] The name of the pusher channel.
  # @argument socket_id [String] The id of the pusher socket.
  #
  # Returns an auth token from Pusher that looks like this
  # {"auth": "some-auth-key"}
  #
  # If there is an error, the response will look like this
  # {"channel_name":["can't be blank"],"socket_id":["can't be blank"]}
  def auth
    errors = param_errors
    return render(json: errors, status: :bad_request) if errors.present?
    return head(:forbidden) unless own_channel?

    render json: Pusher[params[:channel_name]].authenticate(params[:socket_id])
  end

  private

  def param_errors
    message = [I18n.t('errors.empty_params')]
    errors = {}
    errors[:channel_name] = message if params[:channel_name].blank?
    errors[:socket_id] = message if params[:socket_id].blank?
    errors
  end

  def own_channel?
    params[:channel_name] == "private-#{current_user.id}"
  end
end
