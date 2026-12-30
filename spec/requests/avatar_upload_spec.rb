# frozen_string_literal: true

describe 'Avatar uploads', type: :request do
  let(:user) do
    create(:user1).tap { |u| u.update_columns(avatar: 'image/upload/v5/old.jpg') }.reload
  end

  before do
    # Processing is off in tests, which would skip the Cloudinary storage.
    allow_any_instance_of(AvatarUploader).to receive(:enable_processing).and_return(true)
    allow(Cloudinary::Uploader).to receive(:upload).and_return(
      'public_id' => 'new', 'version' => 6, 'format' => 'png',
      'resource_type' => 'image', 'type' => 'upload'
    )
    allow(Cloudinary::Uploader).to receive(:destroy)
  end

  def file(name)
    path = File.join(Dir.mktmpdir, name)
    File.binwrite(path, 'data')
    Rack::Test::UploadedFile.new(path, 'application/octet-stream', true)
  end

  def stored_avatar
    user.reload.read_attribute(:avatar)
  end

  %w[a.jpg a.jpeg a.gif a.png a.webp A.PNG].each do |name|
    it "accepts #{name}" do
      expect(user.update(avatar: file(name))).to be(true)
      expect(stored_avatar).to eq('image/upload/v6/new.png')
    end
  end

  %w[a.txt a.svg a.png.svg noextension].each do |name|
    it "rejects #{name} and keeps the current avatar" do
      expect(user.update(avatar: file(name))).to be(false)
      expect(user.errors[:avatar]).to be_present
      expect(Cloudinary::Uploader).not_to have_received(:upload)
      expect(stored_avatar).to eq('image/upload/v5/old.jpg')
    end
  end

  [
    'https://lh3.googleusercontent.com/a/avatar=s96-c',
    'https://graph.facebook.com/v2.11/123/picture'
  ].each do |url|
    it "saves the remote avatar #{url}" do
      user.remote_avatar_url = url
      user.save!

      expect(Cloudinary::Uploader).to have_received(:upload).with(url, anything)
      expect(stored_avatar).to eq('image/upload/v6/new.png')
    end
  end

  it 'still saves a user whose stored avatar has another extension' do
    user.update_columns(avatar: 'image/upload/v5/old.svg')

    expect(user.reload.update(about: 'Hello')).to be(true)
  end

  it 'shows a readable error on the profile form' do
    user.update_columns(encrypted_password: User.new(password: 'passworD%1').encrypted_password)
    sign_in user.reload

    patch user_registration_path,
          params: { user: { avatar: file('a.txt'), current_password: 'passworD%1' } }

    expect(response.body).to include('You are not allowed to upload')
  end
end
