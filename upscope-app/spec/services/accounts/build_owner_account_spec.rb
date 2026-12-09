require "rails_helper"

RSpec.describe Accounts::BuildOwnerAccount do
  let(:user) { User.new(name: "Jane Doe", timezone: "Asia/Kolkata") }

  it "builds an unsaved account named after the user" do
    account = described_class.new(user).call

    expect(account).to be_new_record
    expect(account.name).to eq("Jane Doe's workspace")
    expect(account.timezone).to eq("Asia/Kolkata")
  end

  it "builds an owner membership on the user" do
    account = described_class.new(user).call
    membership = user.memberships.first

    expect(membership).to be_owner
    expect(membership.account).to eq(account)
  end

  it "builds the owner's email alert channel, saved with the user" do
    user.assign_attributes(email: "jane@example.com", password: "password123")
    user.skip_confirmation!
    account = described_class.new(user).call
    channel = user.memberships.first.email_alert_channel

    expect(channel).to have_attributes(kind: "email", name: "jane@example.com", account: account)
    expect { user.save! }.to change(AlertChannel, :count).by(1)
    expect(channel.reload.membership).to eq(user.memberships.first)
  end

  it "uses a fallback name when the user has no name" do
    user.name = ""
    expect(described_class.new(user).call.name).to eq("My workspace")
  end

  it "keeps the account name within 100 characters" do
    user.name = "a" * 100
    expect(described_class.new(user).call.name.length).to eq(100)
  end
end
