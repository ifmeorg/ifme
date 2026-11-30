# frozen_string_literal: true
class Who5CheckInsController < ApplicationController
  def new
    @who5_check_in = Who5CheckIn.new
  end

  def create
    @who5_check_in = current_user.who5_check_ins.new(who5_check_in_params)
    if @who5_check_in.save
      flash[:autosave_clear_key] = autosave_key_for_path(who5_check_ins_path)
      redirect_to profile_index_path(uid: current_user.uid), notice: t('who5_check_ins.create.success')
    else
      render :new
    end
  end

  private

  def who5_check_in_params
    params.require(:who5_check_in).permit(
      :cheerful_score, :calm_score, :active_score, :rested_score, :interested_score
    )
  end
end
