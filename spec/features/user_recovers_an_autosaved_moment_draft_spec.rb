# frozen_string_literal: true

require 'active_support/testing/time_helpers'

feature 'UserRecoversAnAutosavedMomentDraft', type: :feature, js: true do
  include ActiveSupport::Testing::TimeHelpers

  let(:user) { create :user2 }

  after { travel_back }

  feature 'Recovering an autosaved moment draft' do
    it 'persists a draft across a normal session and offers to restore it' do
      login_as user
      visit new_moment_path
      find('#moment_name').set('Autosaved moment')
      fill_in_textarea('Why I am autosaving this', '#moment_why')

      # Autosave runs on a 2s interval; give it time to persist the draft.
      sleep 2.5

      visit moments_path
      visit new_moment_path

      expect(page).to have_content('You have an unsaved draft from')
      click_button 'Restore draft'

      expect(find('#moment_name').value).to eq('Autosaved moment')
      expect(page).to have_content('Why I am autosaving this')
    end

    it 'keeps the draft through a session timeout and restores it after signing back in' do
      login_as user
      visit new_moment_path
      find('#moment_name').set('Timed out moment')
      fill_in_textarea('Why I am autosaving this', '#moment_why')

      sleep 2.5

      # Jump the server's clock past Devise's 30-minute session timeout
      # (config.timeout_in) without actually waiting 30 minutes.
      travel 31.minutes

      find('#submit').click

      # Devise bounces the stale request to sign-in instead of saving,
      # so the draft must never have been cleared on the client.
      expect(page).to have_content(
        'Your session expired. Please sign in again to continue.'
      )
      expect(page).to have_current_path(new_user_session_path)

      login_as user
      visit new_moment_path

      expect(page).to have_content('You have an unsaved draft from')
      click_button 'Restore draft'

      expect(find('#moment_name').value).to eq('Timed out moment')
      expect(page).to have_content('Why I am autosaving this')
    end
  end
end
