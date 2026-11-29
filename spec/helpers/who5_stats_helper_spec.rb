# frozen_string_literal: true
describe Who5StatsHelper, type: :controller do
  let(:user) { create(:user1) }

  controller(ProfileController) do
  end

  before(:example) do
    sign_in user
  end

  describe '#who5_history' do
    it 'is empty when the user has no check-ins' do
      expect(controller.who5_history(user)).to be_empty
    end

    it 'orders check-ins most recent first' do
      older = create(:who5_check_in, user_id: user.id, created_at: 1.month.ago)
      newer = create(:who5_check_in, user_id: user.id, created_at: 1.day.ago)
      expect(controller.who5_history(user)).to eq [newer, older]
    end
  end

  describe '#who5_delta' do
    it 'is nil with fewer than 2 check-ins' do
      check_ins = [create(:who5_check_in, user_id: user.id)]
      expect(controller.who5_delta(check_ins)).to be_nil
    end

    it 'is the percentage-point difference between the two most recent check-ins' do
      previous = create(:who5_check_in, user_id: user.id, cheerful_score: 2, calm_score: 2,
                                         active_score: 2, rested_score: 2, interested_score: 2, created_at: 1.month.ago)
      latest = create(:who5_check_in, user_id: user.id, cheerful_score: 4, calm_score: 4,
                                       active_score: 4, rested_score: 4, interested_score: 4, created_at: 1.day.ago)
      check_ins = [latest, previous]
      expect(controller.who5_delta(check_ins)).to eq 40
    end

    it 'is negative when the score dropped' do
      previous = create(:who5_check_in, user_id: user.id, cheerful_score: 4, calm_score: 4,
                                         active_score: 4, rested_score: 4, interested_score: 4, created_at: 1.month.ago)
      latest = create(:who5_check_in, user_id: user.id, cheerful_score: 2, calm_score: 2,
                                       active_score: 2, rested_score: 2, interested_score: 2, created_at: 1.day.ago)
      check_ins = [latest, previous]
      expect(controller.who5_delta(check_ins)).to eq(-40)
    end
  end
end
