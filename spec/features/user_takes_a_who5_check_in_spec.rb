# frozen_string_literal: true

feature 'UserTakesAWho5CheckIn', type: :feature, js: true do
  let(:user) { create(:user1) }

  def select_all_scores(label)
    Who5CheckIn::ITEM_ATTRIBUTES.each do |attr|
      select label, from: "who5_check_in_#{attr}"
    end
  end

  feature 'Biweekly reminder cadence' do
    it 'shows the reminder when the user has never checked in' do
      login_as user
      visit root_path
      expect(page).to have_content("It's been a couple weeks since your last well-being check-in.")
    end

    it 'shows the reminder again once 2 or more weeks have passed since the last check-in' do
      create(:who5_check_in, user_id: user.id, created_at: 2.weeks.ago)
      login_as user
      visit root_path
      expect(page).to have_content("It's been a couple weeks since your last well-being check-in.")
    end

    it 'hides the reminder within 2 weeks of the last check-in' do
      create(:who5_check_in, user_id: user.id, created_at: 1.week.ago)
      login_as user
      visit root_path
      expect(page).to_not have_content("It's been a couple weeks since your last well-being check-in.")
    end
  end

  feature 'Submitting a check-in' do
    it 'can be reached from the reminder banner, scores correctly, clears the reminder, and shows on the profile' do
      login_as user
      visit root_path

      click_link 'Take your WHO-5 check-in'
      expect(find('.pageTitle')).to have_content 'WHO-5 Well-Being Check-In'

      select_all_scores('Most of the time')
      find('#submit').click

      expect(page).to have_content 'Thanks for checking in!'
      expect(page).to have_content 'Your latest well-being score is'
      expect(page).to have_content '80'

      visit root_path
      expect(page).to_not have_content("It's been a couple weeks since your last well-being check-in.")
    end

    it 'shows the crisis modal when the average remains low after a high score' do
      login_as user
      visit new_who5_check_in_path

      select_all_scores('At no time')
      find('#submit').click

      expect(page).to have_current_path(profile_index_path(uid: user.uid))
      within('.modal', wait: 10) do
        click_button 'Acknowledged, I am going to tend to my needs.'
      end
      expect(page).to have_no_selector('.modal')

      visit new_who5_check_in_path
      select_all_scores('All of the time')
      find('#submit').click

      expect(page).to have_current_path(profile_index_path(uid: user.uid))
      within('.modal', wait: 10) do
        expect(page).to have_content('How are you doing?')
      end
    end

    it 'shows a point-difference delta and history after a second check-in' do
      create(:who5_check_in, user_id: user.id, score: 2, created_at: 1.week.ago)
      login_as user
      visit new_who5_check_in_path

      select_all_scores('Most of the time')
      find('#submit').click

      expect(page).to have_content '+40 since your last check-in'
      expect(page).to have_css('.who5History li', count: 2)
    end
  end
end
