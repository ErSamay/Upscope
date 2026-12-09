require "rails_helper"

RSpec.describe Check::Secrets::Http do
  def errors_for(**attrs)
    secrets = described_class.new(**attrs)
    secrets.validate
    secrets.errors.full_messages
  end

  it "drops blank header rows and strips values, from an array or a form hash" do
    rows = [ { name: " X-Token ", value: " abc " }, { name: "", value: "" } ]

    expect(described_class.new(headers: rows).headers).to eq([ { "name" => "X-Token", "value" => "abc" } ])
    expect(described_class.new(headers: { "0" => { "name" => "A", "value" => "1" } }).headers).to eq([ { "name" => "A", "value" => "1" } ])
  end

  it "accepts valid headers, body and auth" do
    expect(errors_for(headers: [ { name: "Authorization", value: "Bearer x" } ], body: "{}", auth_username: "u", auth_password: "p")).to be_empty
  end

  {
    "a line break" => [ [ { name: "X-Test", value: "a\r\nInjected: b" } ], "Headers has a line break in the value of X-Test" ],
    "Host" => [ [ { name: "Host", value: "evil.com" } ], "Headers cannot set the Host header" ],
    "Proxy-*" => [ [ { name: "proxy-authorization", value: "x" } ], "Headers cannot set the proxy-authorization header" ],
    "a bad name" => [ [ { name: "X Test", value: "x" } ], "Headers has an invalid header name: X Test" ],
    "a long value" => [ [ { name: "X-Long", value: "a" * 2001 } ], "Headers has a value that is too long for X-Long" ],
    "21 headers" => [ (1..21).map { { name: "X-#{it}", value: "v" } }, "Headers can have at most 20 rows" ]
  }.each do |label, (headers, message)|
    it "rejects #{label}" do
      expect(errors_for(headers: headers)).to eq([ message ])
    end
  end

  it "limits the body to 10,000 bytes" do
    expect(errors_for(body: "é" * 5_000)).to be_empty
    expect(errors_for(body: "é" * 5_001)).to eq([ "Body is too long (at most 10000 bytes)" ])
  end

  it "needs a username for a password, and drops a password without one from to_h" do
    expect(errors_for(auth_password: "secret")).to eq([ "Auth password needs a username" ])
    expect(described_class.new(auth_password: "secret").to_h).to eq({})
    expect(described_class.new(auth_username: "u", auth_password: "p").basic_auth).to eq(%w[u p])
  end
end
