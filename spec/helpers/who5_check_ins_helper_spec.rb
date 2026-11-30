# frozen_string_literal: true
describe Who5CheckInsHelper, type: :controller do
  let(:user) { create(:user1) }

  controller(ProfileController) do
  end

  before(:example) do
    sign_in user
  end

  describe '#new_who5_check_in_props' do
    it 'marks each score field as required' do
      props = controller.new_who5_check_in_props(Who5CheckIn.new)
      score_inputs = props[:inputs].select { |input| input[:type] == 'select' }

      expect(score_inputs.size).to eq Who5CheckIn::ITEM_ATTRIBUTES.size
      expect(score_inputs).to all(include(required: true))
    end
  end

  describe '#who5_reminder_due?' do
    it 'is true when the user has no check-ins' do
      expect(controller.who5_reminder_due?).to be true
    end

    it 'is true when the last check-in was 2 or more weeks ago' do
      create(:who5_check_in, user_id: user.id, created_at: 2.weeks.ago)
      expect(controller.who5_reminder_due?).to be true
    end

    it 'is false when the last check-in was within the last 2 weeks' do
      create(:who5_check_in, user_id: user.id, created_at: 1.week.ago)
      expect(controller.who5_reminder_due?).to be false
    end
  end

  describe '#who5_chart_data' do
    it 'returns an empty hash when there are no check-ins' do
      expect(controller.who5_chart_data(controller.who5_history(user))).to eq({})
    end

    it 'maps each check-in date to its percentage score' do
      check_in = create(:who5_check_in, user_id: user.id, score: 5)
      expect(controller.who5_chart_data(controller.who5_history(user))).to eq(check_in.created_at.to_date => 100)
    end

    it 'excludes check-ins older than 6 months' do
      create(:who5_check_in, user_id: user.id, created_at: 7.months.ago)
      expect(controller.who5_chart_data(controller.who5_history(user))).to eq({})
    end

    it 'includes a check-in made earlier today, regardless of the viewer\'s time zone' do
      check_in = create(:who5_check_in, user_id: user.id, created_at: Time.current.beginning_of_day + 1.hour)

      Time.use_zone('American Samoa') do
        expect(controller.who5_chart_data(controller.who5_history(user)))
          .to eq(check_in.created_at.to_date => check_in.percentage_score)
      end
    end
  end

  describe '#recent_unacknowledged_crisis_who5_check_ins?' do
    it 'is false when there are no check-ins' do
      expect(controller.recent_unacknowledged_crisis_who5_check_ins?(user)).to be false
    end

    it 'is true for a recent unacknowledged low-scoring check-in' do
      create(:who5_check_in, user_id: user.id, score: 0,
                             crisis_prevention_acknowledged: false, created_at: 1.week.ago)
      expect(controller.recent_unacknowledged_crisis_who5_check_ins?(user)).to be true
    end

    it 'is false when the low-scoring check-in is already acknowledged' do
      create(:who5_check_in, user_id: user.id, score: 0,
                             crisis_prevention_acknowledged: true, created_at: 1.week.ago)
      expect(controller.recent_unacknowledged_crisis_who5_check_ins?(user)).to be false
    end

    it 'is false when the low-scoring check-in is older than one month' do
      create(:who5_check_in, user_id: user.id, score: 0,
                             crisis_prevention_acknowledged: false, created_at: 6.weeks.ago)
      expect(controller.recent_unacknowledged_crisis_who5_check_ins?(user)).to be false
    end

    it 'is false when the recent check-in is not low-scoring' do
      create(:who5_check_in, user_id: user.id, created_at: 1.week.ago)
      expect(controller.recent_unacknowledged_crisis_who5_check_ins?(user)).to be false
    end

    it 'does not trigger for an older low score when the latest score and average are not low' do
      create(:who5_check_in, user_id: user.id, score: 0, created_at: 3.weeks.ago)
      create(:who5_check_in, user_id: user.id, score: 5, created_at: 2.weeks.ago)
      create(:who5_check_in, user_id: user.id, score: 5, created_at: 1.week.ago)

      expect(controller.recent_unacknowledged_crisis_who5_check_ins?(user)).to be false
    end

    it 'triggers when the average of at least two recent scores is below 13' do
      create(:who5_check_in, user_id: user.id, score: 2, created_at: 2.weeks.ago)
      create(:who5_check_in, user_id: user.id, score: 3, created_at: 1.week.ago)

      expect(controller.recent_unacknowledged_crisis_who5_check_ins?(user)).to be true
    end

    it 'does not trigger when the average is exactly 13' do
      create(:who5_check_in, user_id: user.id, score: 2, created_at: 2.weeks.ago)
      create(:who5_check_in, user_id: user.id, cheerful_score: 4, calm_score: 3, active_score: 3,
                             rested_score: 3, interested_score: 3, created_at: 1.week.ago)

      expect(controller.recent_unacknowledged_crisis_who5_check_ins?(user)).to be false
    end

    it 'does not trigger the average rule when all recent check-ins are acknowledged' do
      create(:who5_check_in, user_id: user.id, score: 2, crisis_prevention_acknowledged: true,
                             created_at: 2.weeks.ago)
      create(:who5_check_in, user_id: user.id, score: 3, crisis_prevention_acknowledged: true,
                             created_at: 1.week.ago)

      expect(controller.recent_unacknowledged_crisis_who5_check_ins?(user)).to be false
    end

    it 'does not include check-ins older than one month in the average' do
      create(:who5_check_in, user_id: user.id, score: 0, created_at: 6.weeks.ago)
      create(:who5_check_in, user_id: user.id, score: 3, created_at: 1.week.ago)

      expect(controller.recent_unacknowledged_crisis_who5_check_ins?(user)).to be false
    end
  end
end
