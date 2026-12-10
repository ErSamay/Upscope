require "rails_helper"

RSpec.describe HeaderListValidator do
  let(:model) do
    Class.new do
      include ActiveModel::Model
      attr_accessor :headers

      def self.name = "HeaderHolder"

      validates :headers, header_list: { max: 3, reserved: %w[content-type x-upscope-*] }
    end
  end

  def errors_for(rows)
    record = model.new(headers: described_class.normalize(rows))
    record.validate
    record.errors[:headers]
  end

  it "normalizes rows from arrays and form hashes" do
    expect(described_class.normalize([ { name: " A ", value: " 1 " }, { name: "", value: " " } ])).to eq([ { "name" => "A", "value" => "1" } ])
    expect(described_class.normalize({ "0" => { "name" => "B", "value" => "2" } })).to eq([ { "name" => "B", "value" => "2" } ])
  end

  it "accepts valid headers" do
    expect(errors_for([ { name: "Authorization", value: "Bearer x" }, { name: "X-Team", value: "ops" } ])).to be_empty
  end

  {
    [ { name: "Content-Type", value: "text/plain" } ] => "cannot set the Content-Type header: Upscope sets it",
    [ { name: "X-Upscope-Signature", value: "fake" } ] => "cannot set the X-Upscope-Signature header: Upscope sets it",
    [ { name: "Host", value: "evil.com" } ] => "cannot set the Host header",
    [ { name: "Proxy-Authorization", value: "x" } ] => "cannot set the Proxy-Authorization header",
    [ { name: "X Bad", value: "x" } ] => "has an invalid header name: X Bad",
    [ { name: "X-Test", value: "a\r\nInjected: b" } ] => "has a line break in the value of X-Test",
    [ { name: "X-Long", value: "a" * 2001 } ] => "has a value that is too long for X-Long",
    (1..4).map { { name: "X-#{it}", value: "v" } } => "can have at most 3 rows"
  }.each do |rows, message|
    it "rejects with #{message.inspect}" do
      expect(errors_for(rows)).to eq([ message ])
    end
  end
end
