require "rails_helper"

RSpec.describe Check::Settings::Keyword, type: :model do
  it "has defaults and permitted keys" do
    settings = described_class.new

    expect(settings).to have_attributes(keyword_mode: "present", case_sensitive: false)
    # The HTTP settings come first: keyword checks inherit them (spec 016).
    expect(described_class.permitted).to eq(%i[http_method up_status_codes follow_redirects slow_threshold_ms keyword keyword_mode case_sensitive])
  end

  it "validates the keyword and the mode" do
    expect(described_class.new(keyword: "  ")).not_to be_valid
    expect(described_class.new(keyword: "a" * 201)).not_to be_valid
    expect(described_class.new(keyword: "ok", keyword_mode: "maybe")).not_to be_valid
    expect(described_class.new(keyword: "ok", keyword_mode: "absent")).to be_valid
  end

  it "strips the keyword and casts the flag" do
    settings = described_class.new(keyword: "  Welcome back  ", case_sensitive: "1")

    expect(settings.to_h).to eq("keyword" => "Welcome back", "keyword_mode" => "present", "case_sensitive" => true)
  end
end
