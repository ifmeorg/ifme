# frozen_string_literal: true

module Viewer
  extend ActiveSupport::Concern

  def viewer?(user)
    id = user&.id || user
    viewers.include?(id)
  end

  # Paused allies are left out of the viewer picker, so a submitted form does
  # not include them. Keep the ones who were already viewers, so that their
  # access returns when they resume.
  def viewers_keeping_paused(submitted)
    paused_ids = User.where(id: viewers).where.not(paused_at: nil).ids
    Array(submitted).map(&:to_i) | paused_ids
  end

  class_methods do
    def destroy_viewer(user_id, viewer_id)
      where(user_id:).find_each do |instance|
        viewers = instance.viewers

        if viewers.include?(viewer_id)
          viewers.delete(viewer_id)
          update(instance.id, viewers:)
        end
      end
    end
  end
end
