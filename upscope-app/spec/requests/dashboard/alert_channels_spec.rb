require "rails_helper"

RSpec.describe "Integrations", type: :request do
  let(:user) { create(:user, :with_account) }
  let(:account) { user.accounts.sole }
  let(:slack_url) { "https://hooks.slack.com/services/T0001/B0002/abcdefWXYZ" }

  before do
    Alerting::EnsureEmailChannel.new(user.memberships.sole).call
    sign_in user
  end

  it "lists the channel types and the account's channels" do
    create(:alert_channel, :slack, account: account)
    create(:alert_channel, :slack, name: "Other account")

    get "/integrations"

    expect(response).to have_http_status(:ok)
    page = Capybara.string(response.body)
    expect(page).to have_css("[data-testid='channel-type-slack']", text: "Add")
    expect(page).to have_css("[data-testid='channel-type-telegram']", text: "Not configured on this server")
    expect(page).to have_css("[data-testid='channel-type-webhook']", text: "Add")
    expect(page).to have_text("Ops Slack").and have_no_text("Other account")
    expect(response.body).not_to include("abcdefWXYZ")
  end

  it "adds a Slack channel to every monitor" do
    checks = create_list(:check, 2, account: account)

    post "/integrations", params: { alert_channel: { kind: "slack", name: "Ops", attach_to_all: "1", notify_up: "0",
                                                     secret: { webhook_url: " #{slack_url} " } } }

    expect(response).to redirect_to("/integrations")
    expect(flash[:notice]).to eq("Slack channel added.")
    channel = account.alert_channels.slack.sole
    expect(channel).to have_attributes(name: "Ops", notify_up: false, webhook_url: slack_url)
    expect(channel.checks).to match_array(checks)
  end

  it "shows URL errors on the form" do
    post "/integrations", params: { alert_channel: { kind: "teams", name: "Teams", secret: { webhook_url: "https://acme.webhook.office.com/x" } } }

    expect(response).to have_http_status(:unprocessable_content)
    expect(response.body).to include("Microsoft retired these URLs")
  end

  it "masks the URL on edit, keeps it on a blank save, and never lets email be deleted" do
    channel = create(:alert_channel, :slack, account: account)
    get "/integrations/#{channel.id}/edit"
    expect(response.body).to include("https://hooks.slack.com/services/T0…WXYZ")
    expect(response.body).not_to include("abcdefWXYZ")

    patch "/integrations/#{channel.id}", params: { alert_channel: { name: "Renamed", secret: { webhook_url: "" } } }
    expect(channel.reload).to have_attributes(name: "Renamed", webhook_url: slack_url)

    email = account.alert_channels.email.sole
    delete "/integrations/#{email.id}"
    expect(flash[:alert]).to be_present
    expect(AlertChannel.exists?(email.id)).to be true
  end

  it "deletes a channel and its monitor links" do
    channel = create(:alert_channel, :slack, account: account)
    create(:check_alert_channel, alert_channel: channel)

    delete "/integrations/#{channel.id}"

    expect(AlertChannel.exists?(channel.id)).to be false
    expect(CheckAlertChannel.count).to eq(0)
  end

  it "lets an email channel change only its events" do
    email = account.alert_channels.email.sole

    patch "/integrations/#{email.id}", params: { alert_channel: { name: "Hacked", notify_up: "0" } }

    expect(email.reload).to have_attributes(name: user.email, notify_up: false)
  end

  it "refuses members" do
    account.memberships.sole.update_column(:role, "member") # skips the last owner rule (spec 026)

    post "/integrations", params: { alert_channel: { kind: "slack", name: "Ops", secret: { webhook_url: slack_url } } }

    expect(response).to have_http_status(:see_other)
    expect(account.alert_channels.slack).to be_empty
  end

  it "returns 404 for another account's channel" do
    other = create(:alert_channel, :slack)

    get "/integrations/#{other.id}/edit"

    expect(response).to have_http_status(:not_found)
  end

  describe "Telegram" do
    before { stub_const("ENV", ENV.to_h.merge("TELEGRAM_BOT_TOKEN" => "123:abc", "TELEGRAM_BOT_USERNAME" => "UpscopeBot")) }

    it "creates a waiting channel with links, and makes a new link" do
      post "/integrations", params: { alert_channel: { kind: "telegram" } }

      channel = account.alert_channels.telegram.sole
      expect(response).to redirect_to("/integrations/#{channel.id}/edit")
      expect(channel).to have_attributes(state: :waiting, link_code: a_string_matching(/\A[A-Za-z0-9]{32}\z/))

      get "/integrations/#{channel.id}/edit"
      expect(response.body).to include("https://t.me/UpscopeBot?start=#{channel.link_code}", "https://t.me/UpscopeBot?startgroup=#{channel.link_code}")

      old = channel.link_code
      post "/integrations/#{channel.id}/telegram_link"
      expect(channel.reload.link_code).not_to eq(old)
    end
  end
  describe "webhooks (spec 018)" do
    it "creates a webhook with a generated, masked secret, and rotates it" do
      post "/integrations", params: { alert_channel: { kind: "webhook", name: "Hook", secret: { webhook_url: "https://hooks.example.com/x",
                                                                                                 headers: [ { name: "X-Team", value: "ops" } ] } } }

      channel = account.alert_channels.webhook.sole
      expect(channel.signing_secret).to start_with("whsec_")
      expect(channel.typed_secrets.headers).to eq([ { "name" => "X-Team", "value" => "ops" } ])

      get "/integrations/#{channel.id}/edit"
      page = Capybara.string(response.body)
      expect(page.find("[data-testid='masked-secret']").text).to eq("whsec_••••••••#{channel.signing_secret[-4..]}")
      expect(page).to have_text("Requests signed with the old secret will fail verification at once.")

      old = channel.signing_secret
      post "/integrations/#{channel.id}/signing_secret"
      expect(response).to redirect_to("/integrations/#{channel.id}/edit")
      expect(channel.reload.signing_secret).not_to eq(old)
    end

    it "does not let members rotate" do
      channel = create(:alert_channel, :chat, kind: "webhook", name: "Hook", account: account, secret: { webhook_url: "https://hooks.example.com/x" })
      account.memberships.sole.update_column(:role, "member") # skips the last owner rule (spec 026)
      old = channel.signing_secret

      post "/integrations/#{channel.id}/signing_secret"

      expect(channel.reload.signing_secret).to eq(old)
    end
  end
end
