# frozen_string_literal: true
class ReportsController < ApplicationController
  include ReportsHelper
  before_action :authenticate_user!

  def create
    @report = create_report
    if @report
      flash[:autosave_clear_key] = autosave_key_for_path(
        reports_path(uid: params[:uid], comment_id: params[:comment_id])
      )
    end
    redirect_to(
      new_report_path(uid: params[:uid]),
      notice_or_alert(@report)
    )
  end

  private

  def notice_or_alert(report)
    user = User.find_by(uid: params[:uid])
    return { alert: t('reports.report_error', name: user.name) } unless report

    { notice: t('reports.report_sent', name: user.name) }
  end

  def valid_report?(user)
    current_user.ally?(user) &&
      (params[:comment_id].blank? ||
        Comment.exists?(id: params[:comment_id]))
  end

  def create_report
    user = User.find_by(uid: params[:uid])
    return unless valid_report?(user)

    Report.create(reporter_id: current_user.id,
                  reportee_id: user.id,
                  reasons: params[:report][:reasons],
                  comment_id: params[:comment_id])
  end
end
