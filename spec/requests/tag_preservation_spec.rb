# frozen_string_literal: true

describe 'Tag preservation', type: :request do
  let(:user) { create(:user) }
  let(:category) { create(:category, user: user) }
  let(:mood) { create(:mood, user: user) }
  let(:strategy) do
    create(:strategy, :with_published_at, user: user, category: [category.id])
  end
  let!(:moment) do
    create(:moment, :with_published_at, user: user, category: [category.id],
                                        mood: [mood.id],
                                        strategy: [strategy.id])
  end

  before { sign_in user }

  def tags
    saved = Moment.find(moment.id)
    [saved.categories, saved.moods, saved.strategies].map(&:to_a)
  end

  shared_examples 'keeps the moment tags' do
    it do
      request

      expect(response).to have_http_status(:ok).or have_http_status(:found)
      expect(tags).to eq([[category], [mood], [strategy]])
    end
  end

  context 'when creating a secret share' do
    let(:request) { post secret_shares_path, params: { moment: moment.id } }

    it_behaves_like 'keeps the moment tags'
  end

  context 'when cancelling a secret share' do
    let(:request) { delete secret_share_path(id: moment.id) }

    it_behaves_like 'keeps the moment tags'
  end

  context 'when acknowledging crisis prevention' do
    let(:request) { post acknowledge_crisis_prevention_moment_path(moment) }

    it_behaves_like 'keeps the moment tags'
  end

  context 'when acknowledging all crisis prevention' do
    let(:request) { post acknowledge_all_crisis_prevention_moments_path }

    it_behaves_like 'keeps the moment tags'
  end

  context 'when editing a moment with a different tag selected' do
    it 'saves the tags that were sent' do
      new_mood = create(:mood, user: user)

      patch moment_path(moment),
            params: { moment: { category: [category.id], mood: [new_mood.id] },
                      publishing: '1' }

      expect(tags).to eq([[category], [new_mood], []])
    end
  end

  context 'when editing a moment with every tag deselected' do
    it 'removes the tags' do
      patch moment_path(moment),
            params: { moment: { name: 'New name' }, publishing: '1' }

      expect(tags).to eq([[], [], []])
    end
  end

  context 'when editing a strategy with every category deselected' do
    it 'removes the categories' do
      patch strategy_path(strategy),
            params: { strategy: { name: 'New name' }, publishing: '1' }

      expect(Strategy.find(strategy.id).categories).to be_empty
    end
  end
end
