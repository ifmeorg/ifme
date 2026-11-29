# frozen_string_literal: true
module Who5StatsHelper
  def who5_history(user)
    user.who5_check_ins.recent.to_a
  end

  def who5_delta(check_ins)
    return nil if check_ins.size < 2

    check_ins.first.percentage_score - check_ins.second.percentage_score
  end

  def who5_delta_css_class(delta)
    return 'who5DeltaUp' if delta.positive?
    return 'who5DeltaDown' if delta.negative?

    'who5DeltaNeutral'
  end

  def who5_delta_icon(delta)
    return nil if delta.zero?

    delta.positive? ? 'fa-caret-up' : 'fa-caret-down'
  end

  def who5_delta_text(delta)
    delta.zero? ? delta.to_s : format('%+d', delta)
  end
end
