# frozen_string_literal: true
module Who5StatsHelper
  def who5_history(user)
    user.who5_check_ins.order(created_at: :desc)
  end

  def who5_delta(check_ins)
    return nil if check_ins.size < 2

    check_ins.first.percentage_score - check_ins.second.percentage_score
  end
end
