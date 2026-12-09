require "rails_helper"

# == Schema Information
#
# Table name: checks
# Database name: primary
#
#  id                    :bigint           not null, primary key
#  consecutive_failures  :integer          default(0), not null
#  first_failure_at      :datetime
#  interval_seconds      :integer          default(300), not null
#  kind                  :string           default("http"), not null
#  last_checked_at       :datetime
#  last_response_time_ms :integer
#  name                  :string           not null
#  next_check_at         :datetime
#  settings              :jsonb            not null
#  status                :string           default("pending"), not null
#  status_changed_at     :datetime
#  target                :string           not null
#  timeout_seconds       :integer          default(30), not null
#  created_at            :datetime         not null
#  updated_at            :datetime         not null
#  account_id            :bigint           not null
#
# Indexes
#
#  index_checks_on_account_id_and_name    (account_id, lower((name)::text))
#  index_checks_on_account_id_and_status  (account_id,status)
#  index_checks_on_next_check_at_active   (next_check_at) WHERE ((status)::text <> ALL ((ARRAY['paused'::character varying, 'maintenance'::character varying])::text[]))
#  index_checks_on_search                 ((((lower((name)::text) || ' '::text) || lower((target)::text))) gin_trgm_ops) USING gin
#
# Foreign Keys
#
#  fk_rails_...  (account_id => accounts.id)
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
end
