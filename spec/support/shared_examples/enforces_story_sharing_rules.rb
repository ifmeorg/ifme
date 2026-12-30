# frozen_string_literal: true

shared_examples_for :enforces_story_sharing_rules do
  let(:owner) { create(:user) }
  let(:other_story) do
    create(story_factory, :with_published_at, user: owner, viewers: viewers)
  end

  context 'when the user is a mutual ally and a chosen viewer' do
    let(:viewers) { [user.id] }

    before { make_mutual_allies(owner, user) }

    it 'renders the story' do
      visit_other_story
      expect(response).to render_template(:show)
    end
  end

  context 'when the user is a mutual ally but not a chosen viewer' do
    let(:viewers) { [] }

    before { make_mutual_allies(owner, user) }

    it 'redirects away' do
      visit_other_story
      expect(response).to redirect_to(story_index_path)
    end
  end

  context 'when the owner accepted the user as an ally and chose them as a viewer, ' \
          'even though the user has not reciprocated the allyship' do
    let(:viewers) { [user.id] }

    before { create(:allyships_accepted, user: owner, ally: user) }

    it 'renders the story' do
      visit_other_story
      expect(response).to render_template(:show)
    end
  end

  context 'when the user is a chosen viewer with no ally relationship at all' do
    let(:viewers) { [user.id] }

    it 'redirects away' do
      visit_other_story
      expect(response).to redirect_to(story_index_path)
    end
  end

  context 'when the user is neither an ally nor a viewer' do
    let(:viewers) { [] }

    it 'redirects away' do
      visit_other_story
      expect(response).to redirect_to(story_index_path)
    end
  end
end
