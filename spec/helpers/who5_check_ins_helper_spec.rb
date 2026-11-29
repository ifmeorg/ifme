# frozen_string_literal: true
describe Who5CheckInsHelper, type: :controller do
  let(:user) { create(:user1) }

  controller(ProfileController) do
  end

  before(:example) do
    sign_in user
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
      expect(controller.who5_chart_data(user)).to eq({})
    end

    it 'maps each check-in date to its percentage score' do
      check_in = create(:who5_check_in, user_id: user.id, cheerful_score: 5, calm_score: 5,
                                         active_score: 5, rested_score: 5, interested_score: 5)
      expect(controller.who5_chart_data(user)).to eq(check_in.created_at.to_date => 100)
    end

    it 'excludes check-ins older than 6 months' do
      create(:who5_check_in, user_id: user.id, created_at: 7.months.ago)
      expect(controller.who5_chart_data(user)).to eq({})
    end

    it 'includes a check-in made earlier today, regardless of the viewer\'s time zone' do
      check_in = create(:who5_check_in, user_id: user.id, created_at: Time.current.beginning_of_day + 1.hour)

      Time.use_zone('American Samoa') do
        expect(controller.who5_chart_data(user)).to eq(check_in.created_at.to_date => check_in.percentage_score)
      end
    end
  end
end
