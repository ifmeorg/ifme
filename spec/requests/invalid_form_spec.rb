# frozen_string_literal: true

describe 'Invalid form submissions', type: :request do
  let(:user) { create(:user) }
  let(:category) { create(:category, user: user) }

  before { sign_in user }

  def form_props
    node = Nokogiri::HTML(response.body)
                   .css('script.js-react-on-rails-component')
                   .find { |s| s['data-component-name'] == 'Form' }
    JSON.parse(node.text)
  end

  def input(id)
    form_props['inputs'].find { |i| i['id'] == id }
  end

  def checked_values(id)
    input(id)['checkboxes'].select { |c| c['checked'] }.pluck('value')
  end

  %w[moment strategy].each do |model|
    context "with a blank #{model} name" do
      let(:record) { create(model.to_sym, user: user) }
      let(:params) do
        { model => { name: ' ', category: [category.id] } }
      end

      it 'shows the new form again with the selection kept' do
        post public_send("#{model.pluralize}_path"),
             params: params.merge(publishing: '1')

        expect(response).to have_http_status(:ok)
        expect(checked_values("#{model}_category")).to eq([category.id])
        expect(input("#{model}_publishing")['checked']).to be(false)
      end

      it 'keeps the draft choice on the new form' do
        post public_send("#{model.pluralize}_path"),
             params: params.merge(publishing: '0')

        expect(input("#{model}_publishing")['checked']).to be(true)
      end

      it 'shows the edit form again without saving' do
        patch public_send("#{model}_path", record),
              params: params.merge(publishing: '1')

        expect(response).to have_http_status(:ok)
        expect(checked_values("#{model}_category")).to eq([category.id])
        expect(record.reload.name).not_to be_blank
      end
    end
  end

  describe 'JSON requests' do
    let(:moment) { create(:moment, user: user) }
    let(:strategy) { create(:strategy, user: user) }
    let(:mood) { create(:mood, user: user) }

    it 'answers an update without an error' do
      [
        [moment_path(moment), { moment: { name: 'n' }, publishing: '1' }],
        [strategy_path(strategy), { strategy: { name: 'n' }, publishing: '1' }],
        [category_path(category), { category: { name: 'n' } }],
        [mood_path(mood), { mood: { name: 'n' } }]
      ].each do |path, params|
        patch path, params: params, as: :json

        expect(response).to have_http_status(:ok)
      end
    end

    it 'answers a create with its location' do
      post moods_path, params: { mood: { name: 'n' } }, as: :json

      expect(response).to have_http_status(:created)
      expect(response.location).to end_with(mood_path(Mood.last))
    end

    it 'reports validation errors' do
      patch moment_path(moment), params: { moment: { name: ' ' } }, as: :json

      expect(response).to have_http_status(:unprocessable_entity)
    end

    it 'answers a new group with its location' do
      post groups_path,
           params: { group: { name: 'n', description: 'd' } }, as: :json

      expect(response).to have_http_status(:created)
      expect(response.location).to end_with(group_path(Group.last))
    end
  end
end
