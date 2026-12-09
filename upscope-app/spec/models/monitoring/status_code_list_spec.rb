require "rails_helper"

RSpec.describe Monitoring::StatusCodeList do
  it "parses codes and ranges, and normalizes spacing" do
    list = described_class.parse(" 200 - 299 ,401,  503")

    expect(list.to_s).to eq("200-299, 401, 503")
    expect([ 200, 250, 299, 401, 503 ].map { list.include?(it) }).to all(be true)
    expect([ 199, 300, 400, 500 ].map { list.include?(it) }).to all(be false)
  end

  {
    "" => "must list at least one status code",
    "abc" => "has an invalid part: abc. Use codes like 200 or ranges like 200-299",
    "200-" => "has an invalid part: 200-. Use codes like 200 or ranges like 200-299",
    "99, 200" => "has an invalid part: 99. Use codes like 200 or ranges like 200-299",
    "600" => "must use codes from 100 to 599",
    "300-200" => "has a range that goes backwards: 300-200",
    (1..21).map { 200 + it }.join(",") => "can have at most 20 parts"
  }.each do |text, message|
    it "rejects #{text.truncate(20).inspect}" do
      expect { described_class.parse(text) }.to raise_error(ArgumentError, message)
    end
  end
end
