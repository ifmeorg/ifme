# frozen_string_literal: true

class CommentableAuthorizationService
  COMMENTABLE_CLASSES = { 'Moment' => Moment, 'Strategy' => Strategy, 'Meeting' => Meeting }.freeze

  def self.commentable?(type, id, user)
    commentable = find_commentable(type, id)
    return false if commentable.nil?

    new(commentable, user).commentable?
  end

  def self.find_commentable(type, id)
    return if id.blank?

    COMMENTABLE_CLASSES[type]&.find_by(id:)
  end

  def initialize(commentable, user)
    @commentable = commentable
    @user = user
  end

  def commentable?
    return @commentable.member?(@user) if @commentable.is_a?(Meeting)

    owner? || (@commentable.published? && (ally? || viewer?))
  end

  private

  def owner?
    @commentable.user_id == @user.id
  end

  def ally?
    @commentable.user.mutual_allies?(@user)
  end

  def viewer?
    @commentable.viewer?(@user)
  end
end
