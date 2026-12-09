require "rails_helper"

RSpec.describe UrlValidator do
  def error_for(url)
    described_class.error_for(url)
  end

  around do |example|
    original = ENV.fetch("ALLOW_PRIVATE_TARGETS", nil)
    ENV["ALLOW_PRIVATE_TARGETS"] = "false"
    example.run
  ensure
    ENV["ALLOW_PRIVATE_TARGETS"] = original
  end

  %w[https://example.com http://example.com/path?q=1 https://sub.example.co.uk:8443/x HTTPS://EXAMPLE.COM].each do |url|
    it "accepts #{url}" do
      expect(error_for(url)).to be_nil
    end
  end

  it "requires http or https" do
    expect(error_for("example.com")).to eq(:url_scheme)
    expect(error_for("ftp://example.com")).to eq(:url_scheme)
    expect(error_for("javascript:alert(1)")).to eq(:url_scheme)
  end

  it "requires a host" do
    expect(error_for("https://")).to eq(:url_invalid)
  end

  it "rejects text that cannot be parsed" do
    expect(error_for("https://exa mple.com")).to eq(:url_invalid)
  end

  it "rejects credentials" do
    expect(error_for("https://user:pass@site.com")).to eq(:url_credentials)
    expect(error_for("https://user@site.com")).to eq(:url_credentials)
  end

  %w[
    http://localhost http://localhost:3000 http://app.localhost http://printer.local http://db.internal
    http://127.0.0.1 http://10.0.0.5 http://169.254.169.254/latest http://192.168.1.1:8080
    http://[::1]/ http://[fe80::1]/ http://[::ffff:127.0.0.1]/ http://LOCALHOST. http://0.0.0.0
  ].each do |url|
    it "rejects private target #{url}" do
      expect(error_for(url)).to eq(:url_private)
    end
  end

  it "accepts a public IPv6 literal" do
    expect(error_for("http://[2606:4700:4700::1111]/")).to be_nil
  end

  it "does not resolve host names" do
    expect(Resolv).not_to receive(:getaddresses)
    expect(error_for("https://internal-looking-but-public.example.com")).to be_nil
  end

  it "allows private targets when ALLOW_PRIVATE_TARGETS is true" do
    ENV["ALLOW_PRIVATE_TARGETS"] = "true"

    expect(error_for("http://localhost:3000")).to be_nil
    expect(error_for("http://10.0.0.5")).to be_nil
  end

  it "adds the error to the record" do
    check = build(:check, target: "http://127.0.0.1")
    check.validate

    expect(check.errors[:target]).to include("points to a private or local address, which Upscope cannot check")
  end
end
