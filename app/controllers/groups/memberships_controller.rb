# frozen_string_literal: true

module Groups
  class MembershipsController < ApplicationController
    before_action :authenticate_user!

    # POST /groups/:group_id/membership
    def create
      @group = Group.find_by(id: params[:group_id])
      return reject_join unless @group
      return redirect_to_group if @group.member?(current_user)
      return reject_join unless current_user.can_join_group?(@group)

      join_group
    rescue StandardError
      reject_join
    end

    # DELETE /groups/:group_id/membership/
    def destroy
      my_id = current_user.id
      @group = Group.find_by(id: params[:group_id])
      return redirect_to groups_path unless memberships_for(my_id).exists?

      # Cannot leave When you are the only leader
      if @group.leader_ids.uniq == [my_id]
        flash[:alert] = t('groups.leave.error')
      else
        flash[:notice] = notice_destroy(my_id, memberships_for(my_id).destroy_all)
      end
      redirect_to groups_path
    end

    # DELETE /groups/:group_id/membership/:member_id
    def kick
      member_id = params[:member_id]
      @group = Group.find_by(id: params[:group_id])
      # Cannot kick if you are not a leader (hacker prevention)
      if @group.leader_ids.include?(current_user.id)
        flash[:notice] = notice_destroy(member_id, memberships_for(member_id).destroy_all)
      else
        flash[:alert] = t('groups.leave.remove_member_error')
      end
      redirect_to groups_path
    end

    private

    def join_group
      @group.group_members.create!(user: current_user, leader: false)
      GroupNotifier.new(@group, 'new_group_member', current_user)
                   .send_notifications_to(@group.leaders)

      flash[:notice] = t('groups.join.success')
      redirect_to_group
    end

    def reject_join
      flash[:alert] = t('groups.join.group_not_exists')
      redirect_to groups_path
    end

    def redirect_to_group
      respond_to do |format|
        format.html { redirect_to group_path(@group) }
        format.json { render :show, status: :created, location: @group }
      end
    end

    def notice_destroy(id, removed)
      if id == current_user.id
        t('groups.leave.success', group: @group.name)
      else
        t(
          'groups.leave.remove_member_success',
          user: removed.first.user.name,
          group: @group.name
        )
      end
    end

    def memberships_for(id)
      GroupMember.where(user_id: id, group: @group)
    end
  end
end
