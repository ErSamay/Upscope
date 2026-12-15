require "rails_helper"

# == Schema Information
#
# Table name: checks
# Database name: primary
#
#  id                      :bigint           not null, primary key
#  consecutive_failures    :integer          default(0), not null
#  domain_checked_at       :datetime
#  domain_expires_at       :datetime
#  domain_expiry_reminders :boolean          default(TRUE), not null
#  domain_lookup_error     :string
#  domain_lookup_status    :string
#  domain_name             :string
#  first_failure_at        :datetime
#  heartbeat_token         :string
#  interval_seconds        :integer          default(300), not null
#  kind                    :string           default("http"), not null
#  last_checked_at         :datetime
#  last_response_time_ms   :integer
#  name                    :string           not null
#  next_check_at           :datetime
#  secret_settings         :text
#  settings                :jsonb            not null
#  ssl_checked_at          :datetime
#  ssl_expires_at          :datetime
#  ssl_expiry_reminders    :boolean          default(TRUE), not null
#  ssl_issuer              :string
#  ssl_subject             :string
#  status                  :string           default("pending"), not null
#  status_changed_at       :datetime
#  target                  :string
#  timeout_seconds         :integer          default(30), not null
#  created_at              :datetime         not null
#  updated_at              :datetime         not null
#  account_id              :bigint           not null
#  check_group_id          :bigint
#
# Indexes
#
#  index_checks_on_account_id_and_name    (account_id, lower((name)::text))
#  index_checks_on_account_id_and_status  (account_id,status)
#  index_checks_on_check_group_id         (check_group_id)
#  index_checks_on_heartbeat_token        (heartbeat_token) UNIQUE WHERE (heartbeat_token IS NOT NULL)
#  index_checks_on_next_check_at_active   (next_check_at) WHERE ((status)::text <> ALL ((ARRAY['paused'::character varying, 'maintenance'::character varying])::text[]))
#  index_checks_on_search                 ((((lower((name)::text) || ' '::text) || lower((target)::text))) gin_trgm_ops) USING gin
#  index_checks_on_search_null_safe       ((((lower((name)::text) || ' '::text) || lower((COALESCE(target, ''::character varying))::text))) gin_trgm_ops) USING gin
#
# Foreign Keys
#
#  fk_rails_...  (account_id => accounts.id)
#  fk_rails_...  (check_group_id => check_groups.id) ON DELETE => nullify
#
RSpec.describe Check, type: :model do
  subject(:check) { build(:check) }

  it { is_expected.to belong_to(:account) }
  it { is_expected.to validate_length_of(:name).is_at_most(100) }
  it { is_expected.to validate_presence_of(:target) }
  it { is_expected.to validate_length_of(:target).is_at_most(2048) }
  it { is_expected.to validate_inclusion_of(:interval_seconds).in_array(Check::INTERVALS) }
  it { is_expected.to validate_inclusion_of(:timeout_seconds).in_array(Check::TIMEOUTS) }

  it "has string enums for kind and status" do
    expect(described_class.kinds).to eq(Monitoring::CheckTypes::ALL.to_h { [ it.key, it.key ] })
    expect(described_class.statuses.keys).to eq(%w[pending up verifying down paused maintenance])
    expect(described_class.statuses.values).to eq(described_class.statuses.keys)
  end

  it "rejects an unknown kind or status" do
    check.kind = "ftp"
    check.status = "broken"

    expect(check).not_to be_valid
    expect(check.errors.attribute_names).to include(:kind, :status)
  end

  it "defaults to http, pending, 300 and 30" do
    fresh = described_class.new

    expect([ fresh.kind, fresh.status, fresh.interval_seconds, fresh.timeout_seconds ]).to eq([ "http", "pending", 300, 30 ])
    expect(fresh.settings).to eq({})
  end

  it "uses the host as the name when blank" do
    check = create(:check, name: "", target: "https://www.example.com/path")

    expect(check.name).to eq("www.example.com")
  end

  it "keeps a given name" do
    expect(create(:check, name: "Shop").name).to eq("Shop")
  end

  it "strips target and name" do
    check = build(:check, target: "  https://example.com  ", name: "  Shop  ")

    expect([ check.target, check.name ]).to eq([ "https://example.com", "Shop" ])
  end

  it "requires the timeout to be shorter than the interval" do
    check.interval_seconds = 30
    check.timeout_seconds = 60

    expect(check).not_to be_valid
    expect(check.errors[:timeout_seconds]).to include("must be shorter than the check interval")
  end

  it "orders by name case insensitively, then id" do
    account = create(:account)
    b = create(:check, account: account, name: "beta")
    a2 = create(:check, account: account, name: "Alpha")
    a1 = create(:check, account: account, name: "alpha")

    expect(account.checks.ordered).to eq([ a2, a1, b ])
  end

  describe "#reschedule_for_new_interval" do
    it "moves next_check_at earlier for a shorter interval" do
      freeze_time do
        check = build(:check, interval_seconds: 3600, next_check_at: 50.minutes.from_now)
        check.interval_seconds = 60
        check.reschedule_for_new_interval

        expect(check.next_check_at).to eq(1.minute.from_now)
      end
    end

    it "keeps an earlier next_check_at for a longer interval" do
      freeze_time do
        check = build(:check, interval_seconds: 60, next_check_at: 30.seconds.from_now)
        check.interval_seconds = 3600
        check.reschedule_for_new_interval

        expect(check.next_check_at).to eq(30.seconds.from_now)
      end
    end
  end

  it "is destroyed with its account" do
    check = create(:check)

    expect { check.account.destroy }.to change(described_class, :count).by(-1)
  end

  describe "typed settings (spec 011)" do
    let(:account) { create(:account) }

    it "casts settings and drops unknown keys" do
      check = account.checks.create!(kind: "keyword", target: "https://example.com", interval_seconds: 300,
                                     settings: { "keyword" => " Hello ", "case_sensitive" => "1", "evil" => "x" })

      expect(check.reload.settings).to eq("keyword" => "Hello", "keyword_mode" => "present", "case_sensitive" => true)
      expect(check.typed_settings).to be_a(Check::Settings::Keyword)
    end

    it "casts with the final kind whatever the assignment order" do
      check = account.checks.new(settings: { keyword: "Hi" }, kind: "keyword", target: "https://example.com")

      expect(check).to be_valid
      expect(check.settings).to include("keyword" => "Hi")
    end

    it "keeps no settings for http" do
      check = account.checks.create!(target: "https://example.com", settings: { keyword: "x" })

      expect(check.settings).to eq({})
    end

    it "copies settings errors as settings.<attribute>" do
      check = account.checks.new(kind: "keyword", target: "https://example.com", settings: { keyword_mode: "maybe" })

      expect(check).not_to be_valid
      expect(check.errors[:"settings.keyword"]).to eq([ "can't be blank" ])
      expect(check.errors[:"settings.keyword_mode"]).to be_present
    end

    it "rejects an unknown kind without raising" do
      check = account.checks.new(kind: "ftp", target: "https://example.com")

      expect(check).not_to be_valid
      expect(check.errors[:kind]).to be_present
    end

    it "cannot change kind after creation" do
      check = create(:check, account: account)
      check.assign_attributes(kind: "keyword", settings: { keyword: "x" })

      expect(check).not_to be_valid
      expect(check.errors[:kind]).to eq([ "cannot be changed" ])
    end

    it "validates the target as a URL for url types" do
      check = account.checks.new(kind: "keyword", target: "example.com", settings: { keyword: "x" })

      expect(check).not_to be_valid
      expect(check.errors[:target]).to be_present
    end
  end

  describe "heartbeat (spec 014)" do
    let(:account) { create(:account) }

    it "needs no target but a name, and drops a submitted target" do
      check = account.checks.new(kind: "heartbeat", target: "https://example.com", interval_seconds: 30)

      expect(check).not_to be_valid
      expect(check.errors[:name]).to eq([ "can't be blank" ])
      expect(check.errors[:target]).to be_empty
      expect(check.errors[:timeout_seconds]).to be_empty
      expect(check.target).to be_nil

      check.name = "Backup"
      expect(check).to be_valid
    end

    it "still needs a target for other kinds" do
      %w[http keyword ping port].each do |kind|
        check = account.checks.new(kind: kind, name: "x")
        check.validate
        expect(check.errors[:target]).to include("can't be blank"), kind
      end
    end

    it "builds the heartbeat URL from the mailer host" do
      check = build(:check, :heartbeat, heartbeat_token: "a" * 32)

      expect(check.heartbeat_url).to eq("http://example.com/hb/#{'a' * 32}")
      expect(build(:check).heartbeat_url).to be_nil
      expect(Check.generate_heartbeat_token).to match(/\A[A-Za-z0-9_-]{32}\z/)
    end

    it "is found by search without a target" do
      check = create(:check, :heartbeat, account: account, name: "Nightly backup")

      expect(Checks::FilterQuery.new(account.checks, ActionController::Parameters.new(q: "nightly")).call).to eq([ check ])
    end
  end
  describe "secrets (spec 016)" do
    let(:secret) { { headers: [ { name: "X-Token", value: "tok-123" } ], body: "{}", auth_username: "ops", auth_password: "hunter2" } }

    it "round trips encrypted: the column holds no plain secret" do
      check = create(:check, secret: secret)
      raw = Check.connection.select_value("SELECT secret_settings FROM checks WHERE id = #{check.id}")

      expect(raw).not_to include("tok-123", "hunter2", "X-Token")
      expect(check.reload.typed_secrets).to have_attributes(headers: [ { "name" => "X-Token", "value" => "tok-123" } ],
                                                            body: "{}", basic_auth: %w[ops hunter2])
    end

    it "keeps the stored password when the form sends a blank one" do
      check = create(:check, secret: secret)

      check.update!(secret: secret.merge(auth_password: ""))
      expect(check.reload.typed_secrets.basic_auth).to eq(%w[ops hunter2])

      check.update!(secret: secret.merge(auth_username: "", auth_password: ""))
      expect(check.reload.secret_hash).not_to have_key("auth_password")
    end

    it "copies secret errors to the check" do
      check = build(:check, secret: { headers: [ { name: "Host", value: "evil.com" } ] })

      expect(check).not_to be_valid
      expect(check.errors[:"secret.headers"]).to eq([ "cannot set the Host header" ])
    end

    it "ignores secrets for types without them" do
      expect(create(:check, kind: "ping", target: "example.com", secret: secret).secret_settings).to be_nil
    end

    it "rejects HEAD for a keyword check, and a slow threshold above the timeout" do
      keyword = build(:check, kind: "keyword", settings: { keyword: "OK", http_method: "HEAD" })
      slow = build(:check, timeout_seconds: 30, settings: { slow_threshold_ms: 40_000 })

      expect(keyword).not_to be_valid
      expect(keyword.errors[:"settings.http_method"]).to eq([ "Keyword monitors need a method that returns a body." ])
      expect(slow).not_to be_valid
      expect(slow.errors[:"settings.slow_threshold_ms"]).to eq([ "must be below the timeout" ])
    end
  end

  describe "groups and tags (spec 025)" do
    let(:account) { create(:account) }

    it "sets tags from a comma-separated string, creating them in the account" do
      create(:tag, account: account, name: "eu")
      check = create(:check, account: account, tag_names: "EU, Critical ,eu, ")

      expect(check.reload.tags.map(&:name)).to contain_exactly("eu", "critical")
      expect(account.tags.count).to eq(2)
      expect(check.tag_names).to eq("critical, eu")

      check.update!(tag_names: "critical")
      expect(check.reload.tags.map(&:name)).to eq([ "critical" ])
      check.update!(tag_names: "")
      expect(check.reload.tags).to be_empty
    end

    it "allows at most 10 tags with safe names" do
      expect(build(:check, account: account, tag_names: (1..11).map { "t#{it}" }.join(",")).tap(&:valid?).errors[:tag_names])
        .to eq([ "can have at most 10 tags" ])
      expect(build(:check, account: account, tag_names: "ok, <b>")).not_to be_valid
    end

    it "takes a group of its own account only" do
      expect(build(:check, account: account, check_group: create(:check_group))).not_to be_valid
      expect(build(:check, account: account, check_group: create(:check_group, account: account))).to be_valid
    end
  end

  describe "plan rules (spec 031)" do
    let(:account) { create(:account, :free) }

    it "needs an interval at or above the plan minimum, checked only on change" do
      check = build(:check, account: account, interval_seconds: 60)
      expect(check).not_to be_valid
      expect(check.errors[:interval_seconds]).to eq([ "Your plan allows checks every 5 minutes or slower." ])

      check = create(:check, account: create(:account), interval_seconds: 60)
      check.account.update!(plan_key: "free")
      check.name = "Renamed"
      expect(check).to be_valid
    end

    it "needs custom_http for a non-default method, headers, body or basic auth" do
      expect(build(:check, account: account, settings: { http_method: "POST" })).not_to be_valid
      expect(build(:check, account: account, secret: { auth_username: "ops", auth_password: "pw" })).not_to be_valid
      expect(build(:check, account: account, settings: { up_status_codes: "200-299" })).to be_valid
      expect(build(:check, account: create(:account, :starter), interval_seconds: 300, settings: { http_method: "POST" })).to be_valid
    end
  end
end
