# frozen_string_literal: true
module MomentsConcern
  extend ActiveSupport::Concern

  included do
    helper_method :publishing?, :saving_as_draft?
  end

  def publishing?
    params[:publishing] == '1'
  end

  def saving_as_draft?
    !publishing?
  end
end
