# frozen_string_literal: true
module NotificationMailerHelper
  include ERB::Util

  def comment_on_moment_subject(data)
    I18n.t(
      val('comment_on_moment_subject'),
      user: data['user'].to_s,
      moment: data['typename'].to_s
    )
  end

  def comment_on_strategy_subject(data)
    I18n.t(
      val('comment_on_strategy_subject'),
      user: data['user'].to_s,
      strategy: data['typename'].to_s
    )
  end

  def comment_on_meeting_subject(data)
    group_id = Meeting.find(data['typeid']).group_id
    group = Group.find_by(id: group_id).name
    I18n.t(
      val('comment_on_meeting_subject'),
      user: data['user'].to_s,
      meeting: data['typename'].to_s,
      group: group.to_s
    )
  end

  def comment_body(data, key)
    I18n.t(key, user: h(data['user']))
  end

  def comment_text(data, key)
    # Comments are rich text, so strip tags instead of escaping them
    comment = ActionController::Base.helpers.strip_tags(data['comment'].to_s)
    I18n.t(key, comment:)
  end

  def comment_link(link)
    I18n.t(val('comment_link'), link:)
  end

  def new_group_subject(data)
    user_group(data, 'new_group_subject')
  end

  def new_group_body(data)
    link_name = I18n.t('click_here')
    I18n.t(
      val('new_group_body'),
      user: h(data['user']),
      group: h(data['group']),
      description: Group.find_by(id: data['group_id']).description,
      link: link_to(link_name, group_url(data['group_id'])),
      code_of_conduct_link: link_to(t('navigation.code_of_conduct'),
                                    'https://www.contributor-covenant.org/')
    )
  end

  def new_group_member_subject(data)
    I18n.t(
      val('new_group_member_subject'),
      user: data['user'].to_s,
      group: data['group'].to_s
    )
  end

  def add_group_leader_you_subject(data)
    group(data, 'add_group_leader_you_subject')
  end

  def add_group_leader_subject(data)
    user_group(data, 'add_group_leader_subject')
  end

  def add_remove_group_leader_body(data)
    link_name = I18n.t('click_here')
    link = link_to(link_name, group_url(data['group_id']))
    I18n.t(val('add_remove_group_leader_body'),
           group: h(data['group']),
           link:)
  end

  def remove_group_leader_you_subject(data)
    group(data, 'remove_group_leader_you_subject')
  end

  def remove_group_leader_subject(data)
    user_group(data, 'remove_group_leader_subject')
  end

  def update_meeting_subject(data)
    user_meeting_group(data, 'update_meeting_subject')
  end

  def new_meeting_subject(data)
    user_meeting_group(data, 'new_meeting_subject')
  end

  def meeting_body(data)
    meeting = Meeting.find(data['typeid'])
    I18n.t(
      val('meeting_body'),
      subject: h(new_meeting_subject(data)),
      description: meeting.description,
      location: h(meeting.location),
      date: h(meeting.date),
      time: h(meeting.time)
    )
  end

  def new_meeting_link(data)
    link_name = I18n.t('click_here')
    link = link_to(link_name, meeting_url(data['typeid']))
    I18n.t(val('new_meeting_link'), link:)
  end

  def update_meeting_link(data)
    link = body_link(meeting_url(data['typeid']))
    I18n.t(val('update_meeting_link'), link:)
  end

  def remove_meeting_subject(data)
    user_meeting_group(data, 'remove_meeting_subject')
  end

  def join_meeting_subject(data)
    user_meeting_group(data, 'join_meeting_subject')
  end

  def join_meeting_body(data)
    link = body_link(meeting_url(data['typeid']))
    I18n.t(val('join_meeting_body'), meeting: h(data['typename']), link:)
  end

  def val(key)
    "notifications.mailer.#{key}"
  end

  private

  def user_meeting_group(data, key)
    I18n.t(
      val(key),
      user: data['user'].to_s,
      meeting: data['typename'].to_s,
      group: data['group'].to_s
    )
  end

  def group(data, key)
    I18n.t(val(key), group: data['group'].to_s)
  end

  def user_group(data, key)
    I18n.t(val(key), user: data['user'].to_s, group: data['group'].to_s)
  end

  def body_link(path)
    link_to(I18n.t('click_here'), path)
  end
end
