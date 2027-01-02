# frozen_string_literal: true
describe 'NotificationMailer' do
  let(:recipient)  { create(:user1, email: 'some@user.com') }
  let(:medication) { create(:medication, :with_daily_reminder, user_id: recipient.id) }
  let(:medication_reminder) { medication.take_medication_reminder }
  let(:strategy) { create(:strategy, :with_daily_reminder, user_id: recipient.id) }
  let(:group) { create(:group) }
  let(:strategy_reminder) { strategy.perform_strategy_reminder }
  let(:meeting) { create(:meeting) }

  describe '#take_medication' do
    subject(:email) { NotificationMailer.take_medication(medication_reminder) }

    it { expect(email.to).to eq(['some@user.com']) }
    it { expect(email.subject).to eq("if-me.org | Don't forget to take #{medication.name}!") }
  end

  describe '#refill_medication' do
    subject(:email) { NotificationMailer.refill_medication(medication_reminder) }

    it { expect(email.to).to eq(['some@user.com']) }
    it { expect(email.subject).to eq("if-me.org | Your refill for #{medication.name} is coming up soon!") }
  end

  describe '#perform_strategy' do
    subject(:email) { NotificationMailer.perform_strategy(strategy_reminder) }

    it { expect(email.to).to eq(['some@user.com']) }
    it { expect(email.subject).to eq("if-me.org | Don't forget to perform Test Strategy!") }
  end

  describe '#meeting_reminder' do
    let(:member) { create(:meeting_member, meeting: meeting).user }

    subject(:email) { NotificationMailer.meeting_reminder(meeting, member) }

    it 'sends the email to the correct recipient' do
      expect(email.to).to eq([member.email])
    end

    it 'has the correct subject' do
      expected_subject = I18n.t(
        'meetings.reminder_mailer.subject',
        meeting_name: meeting.name,
        time: meeting.time
      )

      expect(email.subject).to eq(expected_subject)
    end

    it 'is addressed to the correct person' do
      expect(email.parts[0].body.parts[0].body.raw_source).to include(member.name)
    end

    it 'includes the meeting location' do
      expect(email.parts[0].body.parts[0].body.raw_source).to include(meeting.location)
    end

    it 'includes the meeting time' do
      expect(email.parts[0].body.parts[0].body.raw_source).to include(meeting.time)
    end

    it 'includes the meeting name' do
      expect(email.parts[0].body.parts[0].body.raw_source).to include(meeting.name)
    end
  end

  describe 'notification' do
    let(:group_link) { "<a href=\"http://localhost:3000/groups/#{group.id}\">click here</a>" }
    let(:meeting_link) { "<a href=\"http://localhost:3000/meetings/#{meeting.id}\">click here</a>" }
    let(:code_of_conduct_link) { '<a href="https://www.contributor-covenant.org/">Code of Conduct</a>' }
    let(:who_triggered_event) { create(:user2) }
    let(:data) do
      {
        user: who_triggered_event.name,
        user_id: who_triggered_event.id,
        uid: who_triggered_event.uid,
        type: type,
        uniqueid: 'some_unique_id',
        group_id: group.id,
        group: group.name
      }.to_json
    end

    context 'when type is accepted_ally_request' do
      let(:type) { 'accepted_ally_request' }

      subject(:email) { NotificationMailer.notification_email(recipient, data) }

      it { expect(email.subject).to eq("if-me.org | #{who_triggered_event.name} accepted your ally request!") }
      it { expect(email.body.encoded).to match("<p>Congrats! You can now share Moments, Strategies, and more with #{who_triggered_event.name}.</p>") }
    end

    context 'when type is new_ally_request' do
      let(:type) { 'new_ally_request' }

      subject(:email) { NotificationMailer.notification_email(recipient, data) }

      it { expect(email.subject).to eq("if-me.org | #{who_triggered_event.name} sent an ally request!") }
      it { expect(email.body.encoded).to match('<p>Please <a href="http://localhost:3000/allies">sign in</a> to accept or reject the request!</p>') }
    end

    context 'when type is new_group' do
      let(:type) { 'new_group' }

      subject(:email) { NotificationMailer.notification_email(recipient, data) }

      it { expect(email.subject).to eq("if-me.org | #{who_triggered_event.name} created a group \"#{group.name}\"") }
      it { expect(email.body.encoded).to match("Hi #{recipient.name},") }
      it { expect(email.body.encoded).to match("<p>#{who_triggered_event.name} created a group \"#{group.name}\":</p><p><i>#{group.description}</i></p><p>To learn more and join, #{group_link}!</p><p>Please follow our #{code_of_conduct_link}!</p>") }
    end

    context 'when type is new_group_member' do
      let(:type) { 'new_group_member' }

      subject(:email) { NotificationMailer.notification_email(recipient, data) }

      it { expect(email.subject).to eq("if-me.org | #{who_triggered_event.name} joined your group \"#{group.name}\"") }
      it { expect(email.body.encoded).to match("Hi #{recipient.name},") }
      it { expect(email.body.encoded).to match("<p>To see \"#{group.name}\", #{group_link}!</p>") }
    end

    context 'when type is add_group_leader' do
      let(:type) { 'add_group_leader' }

      subject(:email) { NotificationMailer.notification_email(recipient, data) }

      it { expect(email.subject).to eq("if-me.org | #{who_triggered_event.name} became a leader of \" #{group.name}\"") }
      it { expect(email.body.encoded).to match("Hi #{recipient.name},") }
      it { expect(email.body.encoded).to match("<p>To see \"#{group.name}\", #{group_link}!</p>") }
    end

    context 'when type is add_group_leader and sender is recipient' do
      let(:type) { 'add_group_leader' }

      subject(:email) { NotificationMailer.notification_email(who_triggered_event, data) }

      it { expect(email.subject).to eq("if-me.org | You became a leader of \"#{group.name}\"") }
      it { expect(email.body.encoded).to match("Hi #{who_triggered_event.name},") }
      it { expect(email.body.encoded).to match("<p>To see \"#{group.name}\", #{group_link}!</p>") }
    end

    context 'when type is remove_group_leader' do
      let(:type) { 'remove_group_leader' }

      subject(:email) { NotificationMailer.notification_email(recipient, data) }

      it { expect(email.subject).to eq("if-me.org | #{who_triggered_event.name} is no longer a leader of \"#{group.name}\"") }
      it { expect(email.body.encoded).to match("Hi #{recipient.name},") }
      it { expect(email.body.encoded).to match("<p>To see \"#{group.name}\", #{group_link}!</p>") }
    end

    context 'when type is remove_group_leader and sender is recipient' do
      let(:type) { 'remove_group_leader' }

      subject(:email) { NotificationMailer.notification_email(who_triggered_event, data) }

      it { expect(email.subject).to eq("if-me.org | You are no longer a leader of \"#{group.name}\"") }
      it { expect(email.body.encoded).to match("Hi #{who_triggered_event.name},") }
      it { expect(email.body.encoded).to match("<p>To see \"#{group.name}\", #{group_link}!</p>") }
    end

    describe 'when meeting notification' do
      let(:data) do
        {
          user: who_triggered_event.name,
          typeid: meeting.id,
          typename: meeting.name,
          cutoff: false,
          type: type,
          uniqueid: 'some_unique_id',
          group: group.name,
          group_id: group.id
        }.to_json
      end

      context 'when type is new_meeting' do
        let(:new_meeting_subject) { "if-me.org | #{who_triggered_event.name} has created a new meeting \"#{meeting.name}\" for \"#{group.name}\"" }
        let(:type) { 'new_meeting' }

        subject(:email) { NotificationMailer.notification_email(recipient, data) }

        it { expect(email.subject).to eq(new_meeting_subject.to_s) }
        it { expect(email.body.encoded).to match("Hi #{recipient.name},") }
        it do
          expect(email.body.encoded).to match([
            "<p>#{new_meeting_subject}</p><p><i>#{meeting.description}</i></p>",
            "<p><strong>Location:</strong> #{meeting.location}</p>",
            "<p><strong>Date:</strong> #{meeting.date}</p><p><strong>Time:</strong> #{meeting.time}</p>",
            "<p>To learn more and attend, <a href=\"http://localhost:3000/groups/#{group.id}\">click here</a>!</p>"
          ].join("\n"))
        end
      end

      context 'when type is update_meeting' do
        let(:update_meeting_subject) { "if-me.org | #{who_triggered_event.name} has updated the meeting \"#{meeting.name}\" for \"#{group.name}\"" }
        let(:type) { 'update_meeting' }

        subject(:email) { NotificationMailer.notification_email(recipient, data) }

        it { expect(email.subject).to eq(update_meeting_subject.to_s) }
        it { expect(email.body.encoded).to match("Hi #{recipient.name},") }
        it do
          expect(email.body.encoded).to match([
            "<p>#{update_meeting_subject}</p><p><i>#{meeting.description}</i></p>",
            "<p><strong>Location:</strong> #{meeting.location}</p>",
            "<p><strong>Date:</strong> #{meeting.date}</p><p><strong>Time:</strong> #{meeting.time}</p>",
            "<p>To learn more, <a href=\"http://localhost:3000/groups/#{group.id}\">click here</a>!</p>"
          ].join("\n"))
        end
      end

      context 'when type is remove_meeting' do
        let(:remove_meeting_subject) { "if-me.org | #{who_triggered_event.name} has cancelled \"#{meeting.name}\" for \"#{group.name}\"" }
        let(:type) { 'remove_meeting' }

        subject(:email) { NotificationMailer.notification_email(recipient, data) }

        it { expect(email.subject).to eq(remove_meeting_subject.to_s) }
        it { expect(email.body.encoded).to match("Hi #{recipient.name},") }
        it { expect(email.body.encoded).to match("<p>To see \"#{group.name}\", #{group_link}!</p>") }
      end

      context 'when type is join_meeting' do
        let(:join_meeting_subject) { "if-me.org | #{who_triggered_event.name} has joined \"#{meeting.name}\" for \"#{group.name}\"" }
        let(:type) { 'join_meeting' }

        subject(:email) { NotificationMailer.notification_email(recipient, data) }

        it { expect(email.subject).to eq(join_meeting_subject.to_s) }
        it { expect(email.body.encoded).to match("Hi #{recipient.name},") }
        it { expect(email.body.encoded).to match("<p>To see \"#{meeting.name}\", #{meeting_link}!</p>") }
      end
    end

    describe 'when type is comment on moment' do
      let(:moment_desc) { 'some_moment_description' }
      let(:phrase_ally) { "<p>Your ally <strong>#{who_triggered_event.name}" }
      let(:comment)     { '</strong> commented:</p><p><i>my_comment</i></p>' }
      let(:link) do
        '<p>To read it, <a href="http://localhost:3000/moments/1">click here</a>!</p>'
      end

      let(:data) do
        {
          user: who_triggered_event.name,
          typeid: 1,
          typename: moment_desc,
          commentid: 2,
          comment: 'my_comment',
          cutoff: false,
          type: 'comment_on_Moment',
          uniqueid: 'some_unique_id'
        }.to_json
      end

      subject(:email) { NotificationMailer.notification_email(recipient, data) }

      it { expect(email.subject).to eq("if-me.org | #{who_triggered_event.name} commented on your moment \"#{moment_desc}\"") }
      it { expect(email.body.encoded).to match(phrase_ally) }
      it { expect(email.body.encoded).to match(comment) }
      it { expect(email.body.encoded).to match(link) }
    end
  end

  describe 'links in user-supplied fields' do
    def link(field)
      %(<a href="https://evil.example/#{field}">O'Brien & #{field}</a>)
    end

    let(:recipient) { create(:user) }
    let(:group) { create(:group, name: link('group'), description: link('description')) }
    let(:meeting) do
      create(:meeting, group:, name: link('meeting'), description: link('about'),
                       location: link('location'), date: link('date'), time: link('time'))
    end

    def email(type)
      data = { type:, user: link('user'), group: group.name, group_id: group.id,
               typename: meeting.name, typeid: meeting.id, comment: link('comment') }
      NotificationMailer.notification_email(recipient.id, data.to_json)
    end

    def linked_fields(type)
      html = Nokogiri::HTML(email(type).html_part.body.decoded)
      html.css('a[href^="https://evil.example"]').map { |a| a['href'].split('/').last }
    end

    {
      'accepted_ally_request' => [],
      'new_group' => %w[description],
      'new_group_member' => [],
      'add_group_leader' => [],
      'remove_group_leader' => [],
      'new_meeting' => %w[about],
      'update_meeting' => %w[about],
      'remove_meeting' => [],
      'join_meeting' => [],
      'comment_on_Moment' => []
    }.each do |type, kept|
      it "keeps only description links in #{type}" do
        expect(linked_fields(type)).to eq(kept)
      end
    end
  end

  describe 'accounts that get no notifications' do
    let(:sender) { create(:user2) }

    def emails_to(user)
      medication = create(:medication, :with_daily_reminder, user_id: user.id)
      strategy = create(:strategy, :with_daily_reminder, user_id: user.id)
      data = { type: 'new_ally_request', user: sender.name, uid: sender.uid }
      [
        NotificationMailer.take_medication(medication.take_medication_reminder),
        NotificationMailer.refill_medication(medication.take_medication_reminder),
        NotificationMailer.perform_strategy(strategy.perform_strategy_reminder),
        NotificationMailer.meeting_reminder(create(:meeting), user),
        NotificationMailer.notification_email(user.id, data.to_json)
      ].map(&:message).grep_v(ActionMailer::Base::NullMail)
    end

    it 'emails an active account' do
      expect(emails_to(create(:user1)).size).to eq(5)
    end

    { 'banned' => { banned: true },
      'paused' => { paused_at: Time.zone.now } }.each do |state, attributes|
      it "emails nothing to a #{state} account" do
        user = create(:user1)

        user.update!(attributes)

        expect(emails_to(user)).to be_empty
      end
    end

    it 'keeps sending reminders after one for a deleted account' do
      deleted = create(:user1)
      active = create(:user2)
      [deleted, active].each do |user|
        create(:medication, :with_daily_reminder, user_id: user.id)
      end
      deleted.destroy!

      MedicationReminders.new.send_take_medication_reminder_emails

      expect(ActionMailer::Base.deliveries.map(&:to)).to eq([[active.email]])
    end
  end
end
