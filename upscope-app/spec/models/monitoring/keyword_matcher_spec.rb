require "rails_helper"

RSpec.describe Monitoring::KeywordMatcher do
  def match?(body, keyword, case_sensitive: false)
    described_class.match?(body, keyword, case_sensitive:)
  end

  it "matches case-insensitive by default and exactly when case sensitive" do
    expect(match?("<h1>Welcome back</h1>", "WELCOME")).to be(true)
    expect(match?("<h1>Welcome back</h1>", "WELCOME", case_sensitive: true)).to be(false)
    expect(match?("<h1>Welcome back</h1>", "Welcome", case_sensitive: true)).to be(true)
  end

  it "handles Unicode case" do
    expect(match?("Merhaba İstanbul", "İSTANBUL")).to be(true)
    expect(match?("Hauptstraße 5", "STRASSE")).to be(true)
    expect(match?("ÉTÉ", "été")).to be(true)
  end

  it "is false for an empty body or keyword" do
    expect(match?("", "x")).to be(false)
    expect(match?(nil, "x")).to be(false)
    expect(match?("body", "")).to be(false)
  end

  it "treats regex characters as text" do
    expect(match?("price: $5.00 (sale)", "$5.00 (sale)")).to be(true)
    expect(match?("abc", "a.c")).to be(false)
  end
end
