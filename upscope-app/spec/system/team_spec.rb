require "rails_helper"

RSpec.describe "Team", type: :system do
  include ActiveJob::TestHelper

  let(:owner) { create(:user, :with_account, name: "Samay") }
  let(:account) { owner.accounts.sole }

  it "invites, the invitee signs up in another session, then the owner changes their role and removes them" do
    sign_in owner
    visit "/team"
    click_button "Invite people"
    within("dialog[open]") do
      fill_in "Emails", with: "ana@example.org"
      find("label", text: "Admin").click
      perform_enqueued_jobs { click_button "Send invitations" }
    end
    expect(page).to have_text("Invitation sent to 1 person.")
    expect(page).to have_css("[data-testid='invitation']", text: "ana@example.org")

    link = ActionMailer::Base.deliveries.last.text_part.body.decoded[%r{http://\S+/invite/\S+}]
    using_session("invitee") do
      visit URI(link).path
      expect(page).to have_text("You are joining #{account.name}.")
      expect(find_field("Email", readonly: true).value).to eq("ana@example.org")
      fill_in "Full name", with: "Ana"
      fill_in "Password", with: "password123"
      click_button "Create account"
      expect(page).to have_current_path("/")
    end

    visit "/team"
    ana = Membership.find_by!(user: User.find_by!(email: "ana@example.org"))
    expect(page).to have_css("#membership_#{ana.id}", text: "Ana")
    select "Member", from: "Role of Ana"
    expect(page).to have_text("Role of Ana changed.")
    expect(ana.reload.role).to eq("member")

    within("#membership_#{ana.id}") { find("button[aria-haspopup]").click }
    click_button "Remove member"
    within("dialog[open]") { click_button "Remove" }
    expect(page).to have_text("Ana was removed.")
    expect(Membership.exists?(ana.id)).to be(false)
  end

  it "switches workspace from the account menu" do
    other = create(:account, name: "Other Co")
    create(:membership, user: owner, account: other, role: "member")
    create(:check, account: other, name: "other-co-api")
    sign_in owner

    visit "/monitors"
    within("[data-testid='sidebar']") do
      find("button[aria-haspopup]", match: :first).click
      click_button "Other Co · Member"
    end

    visit "/monitors"
    expect(page).to have_link("other-co-api")
  end
end
