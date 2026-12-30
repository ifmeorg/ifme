# frozen_string_literal: true

shared_examples_for :blocks_non_owner_write do
  it 'redirects html requests to the resource path' do
    perform_request
    expect(response).to redirect_to(redirect_path)
  end

  it 'renders nothing for json requests' do
    perform_request(headers: { 'ACCEPT' => 'application/json' })
    expect(response.body).to be_empty
  end
end
