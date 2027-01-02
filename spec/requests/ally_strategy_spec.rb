# frozen_string_literal: true

describe "Tagging a moment with an ally's strategy", type: :request do
  let(:owner) { create(:user1) }
  let(:ally) { create(:user2) }
  let(:friend) { create(:user3) }
  let!(:theirs) do
    create(:strategy, :with_published_at, user: ally, viewers: [owner.id],
                                          name: 'Ally Only Plan')
  end
  let(:moment) do
    create(:moment, :with_published_at, user: owner, viewers: [friend.id])
  end

  before do
    [[owner, ally], [owner, friend]].each do |a, b|
      create(:allyships_accepted, user_id: a.id, ally_id: b.id)
      create(:allyships_accepted, user_id: b.id, ally_id: a.id)
    end
  end

  def tag(ids)
    sign_in owner
    patch moment_path(moment),
          params: { publishing: '1',
                    moment: { strategy: ids, viewers: [friend.id] } }
  end

  def attached
    Moment.find(moment.id).strategy_ids
  end

  def page_as(user, path = nil)
    user ? sign_in(user) : sign_out(owner)
    get path || moment_path(moment)
    response.body
  end

  it 'saves it and shows it to the owner' do
    tag([theirs.id])

    expect(attached).to eq([theirs.id])
    expect(page_as(owner)).to include(theirs.name)
  end

  it 'hides it from someone the ally did not share it with' do
    tag([theirs.id])

    expect(page_as(friend)).to include(moment.name)
    expect(response.body).not_to include(theirs.name)
  end

  it 'shows it to a viewer the ally did share it with' do
    create(:allyships_accepted, user_id: friend.id, ally_id: ally.id)
    theirs.update!(viewers: [owner.id, friend.id], category: [])
    tag([theirs.id])

    expect(page_as(friend)).to include(theirs.name)
  end

  it 'hides it from secret share visitors' do
    tag([theirs.id])
    moment.update_columns(secret_share_identifier: SecureRandom.uuid,
                          secret_share_expires_at: 1.day.from_now)
    path = secret_share_path(moment.reload.secret_share_identifier)

    expect(page_as(nil, path)).to include(moment.name)
    expect(response.body).not_to include(theirs.name)
  end

  it 'leaves it out of stats shown to others' do
    tag([theirs.id])

    expect(page_as(friend, profile_index_path(uid: owner.uid)))
      .not_to include(theirs.name)
    expect(page_as(owner, strategies_path)).not_to include(theirs.name)
  end

  {
    'is not shared with the owner' => { viewers: [] },
    'is a draft' => { published_at: nil }
  }.each do |state, attributes|
    context "when the strategy #{state}" do
      before { theirs.update_columns(attributes) }

      it 'cannot be attached' do
        tag([theirs.id])

        expect(attached).to be_empty
      end
    end
  end

  context 'when the ally stops sharing after it was attached' do
    before do
      tag([theirs.id])
      theirs.update_columns(viewers: [])
    end

    it 'hides it from the owner but keeps it through an edit' do
      expect(page_as(owner)).not_to include(theirs.name)
      expect(page_as(owner, edit_moment_path(moment)))
        .not_to include(theirs.name)

      tag([])

      expect(attached).to eq([theirs.id])
    end
  end

  it 'can be removed while it is still shared' do
    tag([theirs.id])
    tag([])

    expect(attached).to be_empty
  end

  it 'never attaches a strategy from a stranger' do
    stranger = create(:strategy, :with_published_at, viewers: [owner.id],
                                                     user: create(:user_oauth))
    tag([stranger.id])

    expect(attached).to be_empty
  end
end
