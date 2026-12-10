require "rails_helper"

# == Schema Information
#
# Table name: alert_channels
# Database name: primary
#
#  id                   :bigint           not null, primary key
#  config               :jsonb            not null
#  disabled_at          :datetime
#  disabled_reason      :string(255)
#  kind                 :string           not null
#  link_code            :string
#  link_code_expires_at :datetime
#  name                 :string           not null
#  notify_down          :boolean          default(TRUE), not null
#  notify_expiry        :boolean          default(TRUE), not null
#  notify_up            :boolean          default(TRUE), not null
#  secret_config        :text
#  created_at           :datetime         not null
#  updated_at           :datetime         not null
#  account_id           :bigint           not null
#  membership_id        :bigint
#
# Indexes
#
#  index_alert_channels_on_account_id             (account_id)
#  index_alert_channels_on_link_code              (link_code) UNIQUE WHERE (link_code IS NOT NULL)
#  index_alert_channels_one_email_per_membership  (membership_id) UNIQUE WHERE ((kind)::text = 'email'::text)
#
# Foreign Keys
#
#  fk_rails_...  (account_id => accounts.id) ON DELETE => cascade
#  fk_rails_...  (membership_id => memberships.id) ON DELETE => cascade
#
RSpec.describe AlertChannel, type: :model do
  let(:channel) { create(:alert_channel) }

  it { is_expected.to belong_to(:account) }
  it { is_expected.to belong_to(:membership).optional }
  it { is_expected.to validate_presence_of(:name) }

  it "needs a membership for email" do
    channel = build(:alert_channel, membership: nil, account: create(:account), name: "x@example.com")

    expect(channel).not_to be_valid
    expect(channel.errors[:membership]).to be_present
  end

  it "rejects an unknown kind" do
    expect(build(:alert_channel, kind: "pager")).not_to be_valid
  end

  it "knows which events it wants" do
    channel.update!(notify_up: false)

    expect(channel.wants?(:down)).to be(true)
    expect(channel.wants?("up")).to be(false)
    expect { channel.wants?(:maybe) }.to raise_error(ArgumentError)
  end

  it "uses the member's current email address" do
    channel.membership.user.update_columns(email: "new@example.com")

    expect(channel.reload.email_address).to eq("new@example.com")
  end

  it "allows one email channel per membership" do
    expect { create(:alert_channel, membership: channel.membership) }.to raise_error(ActiveRecord::RecordNotUnique)
  end

  it "goes away with its membership and with its account" do
    create(:membership, account: channel.account) # another owner, so this one may go (spec 026)
    expect { channel.membership.destroy! }.to change(described_class, :count).by(-1)

    other = create(:alert_channel)
    expect { other.account.destroy! }.to change(described_class, :count).by(-1)
  end
  describe "chat channels (spec 017)" do
    it "stores the webhook URL encrypted, stripped of spaces" do
      channel = create(:alert_channel, :slack, secret: { webhook_url: " https://hooks.slack.com/services/T0001/B0002/ abcWXYZ \n" })
      raw = AlertChannel.connection.select_value("SELECT secret_config FROM alert_channels WHERE id = #{channel.id}")

      expect(raw).not_to include("hooks.slack.com")
      expect(channel.reload.webhook_url).to eq("https://hooks.slack.com/services/T0001/B0002/abcWXYZ")
    end

    it "masks the URL" do
      expect(build(:alert_channel, :slack).tap(&:validate).masked_webhook_url).to eq("https://hooks.slack.com/services/T0…WXYZ")
    end

    it "validates the URL per provider" do
      errors = ->(url, kind = :slack) { build(:alert_channel, kind, secret: { webhook_url: url }).tap(&:validate).errors[:"secret.webhook_url"] }

      expect(errors.call("http://hooks.slack.com/services/T0/B0/x")).to eq([ "must start with https://" ])
      expect(errors.call("https://u:p@hooks.slack.com/services/T0/B0/x")).to eq([ "must not contain a username or password" ])
      expect(errors.call("https://example.com/services/x")).to eq([ "must be a Slack incoming webhook URL (https://hooks.slack.com/services/...)" ])
      expect(errors.call("https://acme.webhook.office.com/webhookb2/x", :teams))
        .to eq([ "Microsoft retired these URLs. Create a Workflows webhook instead." ])
      expect(errors.call("")).to eq([ "can't be blank" ])
    end

    it "keeps the stored URL when the form sends a blank one, and re-enables on a new URL" do
      channel = create(:alert_channel, :slack)
      channel.disable!("Slack says this webhook no longer exists (404)")

      channel.update!(secret: { webhook_url: "" }, name: "Renamed")
      expect(channel.reload).to have_attributes(webhook_url: "https://hooks.slack.com/services/T0001/B0002/abcdefWXYZ", state: :disabled)

      channel.update!(secret: { webhook_url: "https://hooks.slack.com/services/T9/B9/new" })
      expect(channel.reload).to have_attributes(state: :active, disabled_reason: nil)
    end

    it "is active only when not disabled and, for Telegram, linked" do
      slack = create(:alert_channel, :slack)
      waiting = create(:alert_channel, :telegram, config: {})
      linked = create(:alert_channel, :telegram)

      expect([ slack, waiting, linked ].map(&:state)).to eq(%i[active waiting active])
      expect(AlertChannel.active).to contain_exactly(slack, linked)
      expect(waiting.wants?(:down)).to be false

      slack.disable!("gone")
      expect(slack.wants?(:down)).to be false
      expect(AlertChannel.active).to contain_exactly(linked)
    end

    it "limits chat channel names to 100 characters" do
      expect(build(:alert_channel, :slack, name: "a" * 101)).not_to be_valid
    end
  end
  describe "webhook channels (spec 018)" do
    def webhook(**secret) = build(:alert_channel, :chat, kind: "webhook", name: "Hook", secret: { webhook_url: "https://hooks.example.com/x", **secret })

    it "generates a signing secret that the form cannot set, and rotates it" do
      channel = webhook(signing_secret: "whsec_mine")
      channel.save!

      expect(channel.signing_secret).to match(/\Awhsec_[A-Za-z0-9_-]{43}\z/)
      old = channel.signing_secret
      channel.rotate_signing_secret!
      expect(channel.reload.signing_secret).not_to eq(old)
    end

    it "validates the URL and the headers" do
      errors = ->(**secret) { webhook(**secret).tap(&:validate).errors.to_hash.slice(:"secret.webhook_url", :"secret.headers") }

      expect(errors.call).to eq({})
      expect(errors.call(webhook_url: "http://hooks.example.com/x")).to eq("secret.webhook_url": [ "must start with https://" ])
      expect(errors.call(webhook_url: "https://10.0.0.1/x"))
        .to eq("secret.webhook_url": [ "points to a private or local address, which Upscope cannot send to" ])
      expect(errors.call(headers: [ { name: "X-Upscope-Signature", value: "fake" } ]))
        .to eq("secret.headers": [ "cannot set the X-Upscope-Signature header: Upscope sets it" ])
    end

    it "allows http when private targets are allowed, for local testing" do
      allow(ENV).to receive(:[]).and_call_original
      allow(ENV).to receive(:[]).with("ALLOW_PRIVATE_TARGETS").and_return("true")

      expect(webhook(webhook_url: "http://localhost:4000/hook")).to be_valid
    end

    it "replaces headers when sent, even with none, and keeps them when not sent" do
      channel = webhook(headers: [ { name: "X-A", value: "1" } ])
      channel.save!

      channel.update!(name: "Renamed")
      expect(channel.reload.typed_secrets.headers).to eq([ { "name" => "X-A", "value" => "1" } ])
      channel.update!(secret: { webhook_url: "", headers: [ { name: "" } ] })
      expect(channel.reload.typed_secrets).to have_attributes(headers: [], webhook_url: "https://hooks.example.com/x")
    end
  end
end
