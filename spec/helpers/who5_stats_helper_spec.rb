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
    def create_check_in_with_score(score)
      create(
        :who5_check_in,
        user_id: user.id,
        score: score
      )
    end

    it 'is nil with no check-ins' do
      expect(controller.who5_delta([])).to be_nil
    end

    it 'is nil with one check-in' do
      expect(controller.who5_delta([create_check_in_with_score(3)])).to be_nil
    end

    it 'is the percentage-point difference between the two most recent check-ins' do
      check_ins = [create_check_in_with_score(4), create_check_in_with_score(2)]
      expect(controller.who5_delta(check_ins)).to eq 40
    end

    it 'is negative when the score dropped' do
      check_ins = [create_check_in_with_score(2), create_check_in_with_score(4)]
      expect(controller.who5_delta(check_ins)).to eq(-40)
    end

    it 'is zero when the scores are unchanged' do
      check_ins = [create_check_in_with_score(3), create_check_in_with_score(3)]
      expect(controller.who5_delta(check_ins)).to eq 0
    end
  end

  describe '#who5_delta_css_class' do
    it 'uses the upward class for a positive delta' do
      expect(controller.who5_delta_css_class(1)).to eq 'who5DeltaUp'
    end

    it 'uses the downward class for a negative delta' do
      expect(controller.who5_delta_css_class(-1)).to eq 'who5DeltaDown'
    end

    it 'uses the neutral class for an unchanged score' do
      expect(controller.who5_delta_css_class(0)).to eq 'who5DeltaNeutral'
    end
  end

  describe '#who5_delta_icon' do
    it 'is an upward caret for a positive delta' do
      expect(controller.who5_delta_icon(1)).to eq 'fa-caret-up'
    end

    it 'is a downward caret for a negative delta' do
      expect(controller.who5_delta_icon(-1)).to eq 'fa-caret-down'
    end

    it 'is nil for an unchanged score' do
      expect(controller.who5_delta_icon(0)).to be_nil
    end
  end

  describe '#who5_delta_text' do
    it 'shows a plus sign for a positive delta' do
      expect(controller.who5_delta_text(40)).to eq '+40'
    end

    it 'shows a minus sign for a negative delta' do
      expect(controller.who5_delta_text(-40)).to eq '-40'
    end

    it 'shows an unsigned zero for an unchanged score' do
      expect(controller.who5_delta_text(0)).to eq '0'
    end
  end
end
