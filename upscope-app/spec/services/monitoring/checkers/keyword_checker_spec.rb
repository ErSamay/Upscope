require "rails_helper"

RSpec.describe Monitoring::Checkers::KeywordChecker do
  def keyword_check(keyword: "Welcome", mode: "present", case_sensitive: false)
    build(:check, kind: "keyword", target: "https://example.com/", timeout_seconds: 10,
                  settings: { keyword: keyword, keyword_mode: mode, case_sensitive: case_sensitive })
  end

  before { stub_dns("example.com" => "93.184.215.14") }

  it "is the checker for keyword" do
    expect(Monitoring::Checkers.for("keyword")).to eq(described_class)
  end

  it "passes when a required keyword is present" do
    stub_request(:get, "https://example.com/").to_return(status: 200, body: "<h1>welcome back</h1>")

    outcome = described_class.new(keyword_check).call

    expect(outcome).to have_attributes(passed: true, status_code: 200)
    expect(outcome.details).to include(keyword_found: true, resolved_ip: "93.184.215.14")
  end

  it "fails with keyword_missing when a required keyword is missing" do
    stub_request(:get, "https://example.com/").to_return(status: 200, body: "<h1>Hello</h1>")

    outcome = described_class.new(keyword_check).call

    expect(outcome).to have_attributes(passed: false, error_code: "keyword_missing", error_message: "Keyword not found", status_code: 200)
    expect(outcome.details).to include(keyword_found: false)
    expect(outcome.response_time_ms).not_to be_nil
  end

  it "respects case sensitivity" do
    stub_request(:get, "https://example.com/").to_return(status: 200, body: "welcome")

    expect(described_class.new(keyword_check(case_sensitive: true)).call.error_code).to eq("keyword_missing")
  end

  it "fails with keyword_found when an unwanted keyword is found, and passes without it" do
    stub_request(:get, "https://example.com/").to_return({ status: 200, body: "Service unavailable" }, { status: 200, body: "All good" })
    check = keyword_check(keyword: "service unavailable", mode: "absent")

    expect(described_class.new(check).call).to have_attributes(passed: false, error_code: "keyword_found", error_message: "Keyword found")
    expect(described_class.new(check).call).to have_attributes(passed: true)
  end

  it "checks the HTTP status first" do
    stub_request(:get, "https://example.com/").to_return(status: 500, body: "Service unavailable")

    outcome = described_class.new(keyword_check(keyword: "Service unavailable", mode: "absent")).call

    expect(outcome).to have_attributes(passed: false, error_code: "unexpected_status", status_code: 500)
  end

  it "returns HTTP failures as they are" do
    stub_request(:get, "https://example.com/").to_timeout

    expect(described_class.new(keyword_check).call).to have_attributes(passed: false, error_code: "timeout")
  end

  it "decodes the body with the charset from Content-Type" do
    body = "Café ouvert".encode("ISO-8859-1").b
    stub_request(:get, "https://example.com/").to_return(status: 200, body: body, headers: { "Content-Type" => "text/html; charset=ISO-8859-1" })

    expect(described_class.new(keyword_check(keyword: "café")).call).to have_attributes(passed: true)
  end

  it "scrubs binary bodies and an unknown charset" do
    stub_request(:get, "https://example.com/").to_return(status: 200, body: "\xFF\xD8\xFF\xE0binary".b,
                                                         headers: { "Content-Type" => "image/jpeg; charset=nonsense" })

    expect(described_class.new(keyword_check).call).to have_attributes(passed: false, error_code: "keyword_missing")
  end
end
