# frozen_string_literal: true

describe Who5CheckIn, type: :model do
  let(:user) { create(:user1) }
  let(:valid_attributes) do
    {
      cheerful_score: 3,
      calm_score: 3,
      active_score: 3,
      rested_score: 3,
      interested_score: 3,
      user_id: user.id
    }
  end

  describe 'validations' do
    it 'is valid with all item scores between 0 and 5' do
      expect(described_class.new(valid_attributes)).to be_valid
    end

    it 'rejects non-integer scores even when coercion produces an in-range value' do
      ['garbage', '1.5'].each do |score|
        check_in = described_class.new(valid_attributes.merge(cheerful_score: score))

        expect(check_in).not_to be_valid
        expect(check_in.errors[:cheerful_score]).not_to be_empty
      end
    end

    it 'belongs to a user' do
      check_in = described_class.new(valid_attributes.except(:user_id))
      expect(check_in).not_to be_valid
    end

    Who5CheckIn::ITEM_ATTRIBUTES.each do |attr|
      it "is invalid when #{attr} is nil" do
        check_in = described_class.new(valid_attributes.merge(attr => nil))
        expect(check_in).not_to be_valid
      end

      it "is invalid when #{attr} is below 0" do
        check_in = described_class.new(valid_attributes.merge(attr => -1))
        expect(check_in).not_to be_valid
      end

      it "is invalid when #{attr} is above 5" do
        check_in = described_class.new(valid_attributes.merge(attr => 6))
        expect(check_in).not_to be_valid
      end
    end
  end

  describe '#total_score' do
    it 'sums the 5 item scores' do
      check_in = described_class.new(valid_attributes)
      expect(check_in.total_score).to eq 15
    end
  end

  describe '#percentage_score' do
    it 'converts the total score to a 0-100 percentage' do
      check_in = described_class.new(valid_attributes)
      expect(check_in.percentage_score).to eq 60
    end

    it 'returns 100 when all items are maxed' do
      check_in = described_class.new(valid_attributes.merge(uniform_scores(5)))
      expect(check_in.percentage_score).to eq 100
    end

    it 'returns 0 when all items are at the minimum' do
      check_in = described_class.new(valid_attributes.merge(uniform_scores(0)))
      expect(check_in.percentage_score).to eq 0
    end
  end

  describe '#low_score?' do
    it 'is true when the total raw score is below 13' do
      check_in = described_class.new(
        valid_attributes.merge(cheerful_score: 3, calm_score: 3, active_score: 2,
                                rested_score: 2, interested_score: 2)
      )
      expect(check_in).to be_low_score
    end

    it 'is false when the total raw score is exactly 13' do
      check_in = described_class.new(
        valid_attributes.merge(cheerful_score: 3, calm_score: 3, active_score: 3,
                                rested_score: 2, interested_score: 2)
      )
      expect(check_in).not_to be_low_score
    end

    it 'is false when the total raw score is 13 or above, even if an item is 0 or 1' do
      check_in = described_class.new(
        valid_attributes.merge(cheerful_score: 5, calm_score: 5, active_score: 5,
                                rested_score: 5, interested_score: 1)
      )
      expect(check_in).not_to be_low_score
    end
  end

  describe 'USER_DATA_ATTRIBUTES' do
    it 'includes the item scores and timestamps' do
      expect(described_class::USER_DATA_ATTRIBUTES).to eq(
        %w[id cheerful_score calm_score active_score rested_score
           interested_score created_at updated_at]
      )
    end
  end

  def uniform_scores(value)
    Who5CheckIn::ITEM_ATTRIBUTES.index_with(value).transform_keys(&:to_sym)
  end
end
