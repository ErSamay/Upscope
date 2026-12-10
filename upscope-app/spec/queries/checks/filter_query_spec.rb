require "rails_helper"

RSpec.describe Checks::FilterQuery do
  let(:account) { create(:account) }

  def query(params)
    described_class.new(account.checks, ActionController::Parameters.new(params)).call
  end

  def make(name, target: "https://#{name.downcase.tr(' ', '-')}.example.com", **attrs)
    create(:check, account: account, name: name, target: target, **attrs)
  end

  it "searches name and URL, case-insensitive" do
    api = make("Shop API")
    by_url = make("Blog", target: "https://api.blog.example.com")
    make("Home")

    expect(query(q: "  api ")).to contain_exactly(api, by_url)
  end

  it "treats % and _ as literal characters" do
    percent = make("100% done", target: "https://one.example.com")
    make("100 done", target: "https://two.example.com")
    underscore = make("a_b", target: "https://three.example.com")
    make("axb", target: "https://four.example.com")

    expect(query(q: "%")).to eq([ percent ])
    expect(query(q: "a_b")).to eq([ underscore ])
  end

  it "filters by status and kind and combines filters" do
    down_api = make("API", status: "down")
    make("API 2", status: "up")
    make("Other", status: "down")

    expect(query(status: "down", q: "api")).to eq([ down_api ])
    expect(query(kind: "http").size).to eq(3)
  end

  it "ignores unknown values" do
    make("A")

    expect(query(status: "exploded", kind: "ftp", sort: "drop_table").size).to eq(1)
    expect(described_class.normalize(ActionController::Parameters.new(sort: "drop_table"))[:sort]).to eq("name")
  end

  it "caps the search at 100 characters" do
    expect(described_class.normalize(ActionController::Parameters.new(q: "a" * 300))[:q].length).to eq(100)
  end

  it "sorts by name, status, last checked and created, with id last" do
    beta = make("beta", status: "up", last_checked_at: 1.minute.ago, created_at: 3.days.ago)
    alpha = make("Alpha", status: "paused", last_checked_at: nil, created_at: 1.day.ago)
    gamma = make("gamma", status: "down", last_checked_at: 5.minutes.ago, created_at: 2.days.ago)
    delta = make("delta", status: "verifying", created_at: 4.days.ago)
    pending = make("epsilon", status: "pending", created_at: 5.days.ago)

    expect(query({})).to eq([ alpha, beta, delta, pending, gamma ])
    expect(query(sort: "status")).to eq([ gamma, delta, pending, beta, alpha ])
    expect(query(sort: "last_checked").first(2)).to eq([ beta, gamma ])
    expect(query(sort: "created")).to eq([ alpha, gamma, beta, delta, pending ])
  end

  it "knows when a filter is set" do
    expect(described_class.new(account.checks, ActionController::Parameters.new(sort: "status"))).not_to be_filtered
    expect(described_class.new(account.checks, ActionController::Parameters.new(q: "x"))).to be_filtered
  end

  describe "group and tag filters (spec 025)" do
    let(:account) { create(:account) }

    it "filters by group, ungrouped, and tag" do
      group = create(:check_group, account: account)
      grouped = create(:check, account: account, check_group: group, name: "a")
      loose = create(:check, account: account, name: "b", tag_names: "eu")
      tag = account.tags.find_by!(name: "eu")

      expect(described_class.new(account.checks, group_id: group.id.to_s).call).to eq([ grouped ])
      expect(described_class.new(account.checks, group_id: "none").call).to eq([ loose ])
      expect(described_class.new(account.checks, tag_id: tag.id.to_s).call).to eq([ loose ])
      expect(described_class.new(account.checks, group_id: "junk").call).to contain_exactly(grouped, loose)
      expect(described_class.new(account.checks, tag_id: tag.id.to_s)).to be_filtered
    end
  end
end
