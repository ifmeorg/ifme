# frozen_string_literal: true

class GroupsController < ApplicationController
  include GroupsHelper
  include GroupsFormHelper

  before_action :authenticate_user!
  find_resource_by_slug :group, redirect_to: :groups_path
  before_action :set_group, only: %i[show edit update destroy]

  # GET /groups
  # GET /groups.json
  def index
    @groups = current_user.groups
                          .order('groups.created_at DESC')
    @page_new = t('groups.new')
    @available_groups = current_user.available_groups('groups.created_at DESC')
  end

  # GET /groups/1
  # GET /groups/1.json
  def show
    is_member = @group.member?(current_user)
    return redirect_to_path(groups_path) unless is_member || current_user.can_join_group?(@group)

    @meetings = @group.meetings.includes(:leaders) if is_member

    @page_new = t('meetings.new') if @group.led_by?(current_user)
  end

  # GET /groups/new
  def new
    @group = Group.new
  end

  # GET /groups/1/edit
  def edit
    return if @group.leaders.include?(current_user)

    flash[:error] = t('groups.form.error_edit_permission')
    redirect_to_path(groups_path)
  end

  # POST /groups
  # POST /groups.json
  def create
    @group = Group.new(group_params)
    if @group.save
      leader = new_group_leader
      if leader.save
        notify_allies
        return redirect_to_group
      end
    end
    errors = @group.errors || leader.errors
    render_new(errors)
  end

  # PATCH/PUT /groups/1
  # PATCH/PUT /groups/1.json
  def update
    return redirect_to_path(groups_path) unless @group.leaders.include?(current_user)

    if @group.update(group_params)
      update_leaders
      flash[:autosave_clear_key] = autosave_key_for_path(groups_path)
      redirect_to_path(groups_path)
    else
      respond_to do |format|
        format.html { render :edit }
        format.json do
          render json: @group.errors, status: :unprocessable_entity
        end
      end
    end
  end

  # DELETE /groups/1
  # DELETE /groups/1.json
  def destroy
    return redirect_to_path(groups_path) unless @group.leaders.include?(current_user)

    @group.destroy
    redirect_to_path(groups_path)
  end

  private

  def group_params
    params.require(:group).permit(:name, :description)
  end

  def update_leaders
    updated_leader_ids = params[:group][:leader]
    return if updated_leader_ids.nil?

    LeaderUpdater.new(@group, updated_leader_ids.map(&:to_i)).update
  end

  def new_group_leader
    @group.group_members.new(user: current_user, leader: true)
  end

  def notify_allies
    accepted_allies = current_user.allies_by_status(:accepted)
    GroupNotifier.new(@group, 'new_group', current_user)
                 .send_notifications_to(accepted_allies)
  end

  def redirect_to_group
    respond_to do |format|
      format.html do
        flash[:autosave_clear_key] = autosave_key_for_path(groups_path)
        redirect_to group_path(@group)
      end
      format.json { render :show, status: :created, location: @group }
    end
  end

  def render_new(errors)
    respond_to do |format|
      format.html { render :new }
      format.json { render json: errors, status: :unprocessable_entity }
    end
  end
end
