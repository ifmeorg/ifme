# frozen_string_literal: true
module PageRedirectConcern
  extend ActiveSupport::Concern

  included do
    helper_method :if_not_signed_in, :if_not_admin, :redirect_to_path
  end

  class_methods do
    # Blocks the given actions for non-owners, redirecting to "<name>_path".
    # Rails skips the action automatically once a before_action redirects.
    def redirect_unless_owner_for(name, only: %i[edit update destroy])
      before_action(only:) do
        resource = instance_variable_get(:"@#{name}")
        redirect_unless_owner!(resource, send(:"#{name}_path", resource))
      end
    end
  end

  # Redirects to fallback_path unless current_user owns resource.
  def redirect_unless_owner!(resource, fallback_path)
    return if resource.user_id == current_user.id

    redirect_to_path(fallback_path)
  end

  def if_not_signed_in
    return if user_signed_in?

    redirect_to_path(new_user_session_path)
  end

  def if_not_admin
    return redirect_to_path(new_user_session_path) unless user_signed_in?

    return if current_user.admin?

    redirect_to_path('/')
  end

  def redirect_to_path(path)
    respond_to do |format|
      format.html { redirect_to path }
      format.json { head :no_content }
    end
  end
end
