# frozen_string_literal: true
module Who5CheckInsHelper
  include FormHelper
  include Who5StatsHelper

  def new_who5_check_in_props(who5_check_in)
    new_form_props(who5_check_in_form_inputs(who5_check_in), who5_check_ins_path, defer_autosave_clear: true)
  end

  def who5_reminder_due?
    return false unless user_signed_in?

    last = current_user.who5_check_ins.recent.limit(1).first
    last.nil? || last.created_at <= 2.weeks.ago
  end

  def recent_unacknowledged_crisis_who5_check_ins?(user = current_user)
    recent_check_ins = user.who5_check_ins.within_crisis_prevention_window.recent.to_a
    return false unless recent_check_ins.any? { |check_in| !check_in.crisis_prevention_acknowledged }

    return true if recent_check_ins.first.low_score?
    return false if recent_check_ins.size < Who5CheckIn::MINIMUM_CHECK_INS_FOR_ROLLING_AVERAGE

    # WHO's cutoff applies per assessment; the rolling-average trigger is app-defined.
    recent_check_ins.sum(&:total_score) <
      Who5CheckIn::LOW_SCORE_RAW_THRESHOLD * recent_check_ins.size
  end

  def who5_chart_data(check_ins)
    cutoff = 6.months.ago
    check_ins.select { |check_in| check_in.created_at >= cutoff }
             .sort_by(&:created_at)
             .each_with_object({}) do |check_in, hash|
               hash[check_in.created_at.to_date] = check_in.percentage_score
             end
  end

  private

  def who5_check_in_form_inputs(who5_check_in)
    Who5CheckIn::ITEM_ATTRIBUTES.map { |attr| who5_score_input(attr, who5_check_in) }
  end

  def who5_score_input(attr, who5_check_in)
    {
      id: "who5_check_in_#{attr}",
      name: "who5_check_in[#{attr}]",
      type: 'select',
      label: t("who5_check_ins.questions.#{attr}"),
      value: who5_check_in.public_send(attr)&.to_s || '',
      dark: true,
      options: who5_scale_options(attr),
      required: true
    }
  end

  def who5_scale_options(attr)
    [{ id: "#{attr}_blank", value: '', label: t('who5_check_ins.scale.prompt') }] +
      (0..5).map { |value| who5_scale_option(attr, value) }
  end

  def who5_scale_option(attr, value)
    {
      id: "#{attr}_#{value}",
      value: value.to_s,
      label: t("who5_check_ins.scale.#{value}")
    }
  end
end
