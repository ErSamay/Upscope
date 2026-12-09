require "rails_helper"

RSpec.describe Monitoring::Checkers::PingChecker do
  let(:check) { build(:check, kind: "ping", target: "example.com", timeout_seconds: 5) }
  let(:runner) { instance_double(Monitoring::Ping::Runner) }

  before { stub_dns("example.com" => "93.184.215.14") }

  def run = described_class.new(check, runner: runner).call

  it "is the checker for ping" do
    expect(Monitoring::Checkers.for("ping")).to eq(described_class)
  end

  it "passes with the round trip time, pinging the resolved IP" do
    allow(runner).to receive(:call).with(Monitoring::Ping::Command.new(IPAddr.new("93.184.215.14"), timeout: 5).argv, timeout: 5)
                                   .and_return(exit_status: 0, output: "64 bytes: icmp_seq=0 time=22.4 ms", elapsed_ms: 25)

    expect(run).to have_attributes(passed: true, response_time_ms: 22, status_code: nil, details: { resolved_ip: "93.184.215.14" })
  end

  it "passes without a time and logs a warning" do
    allow(runner).to receive(:call).and_return(exit_status: 0, output: "odd output", elapsed_ms: 25)
    allow(Rails.logger).to receive(:warn)

    expect(run).to have_attributes(passed: true, response_time_ms: nil)
    expect(Rails.logger).to have_received(:warn).with(/reply without a time/)
  end

  it "fails with no_ping_reply on a non-zero exit or a timeout" do
    allow(runner).to receive(:call).and_return({ exit_status: 2, output: "100.0% packet loss", elapsed_ms: 5000 }, :timeout)

    2.times do
      expect(run).to have_attributes(passed: false, error_code: "no_ping_reply", error_message: "No ping reply",
                                     details: { resolved_ip: "93.184.215.14" })
    end
  end

  it "fails with dns_failure without running ping" do
    stub_dns("example.com" => [])
    expect(runner).not_to receive(:call)

    expect(run).to have_attributes(passed: false, error_code: "dns_failure")
  end

  it "fails with blocked_target for a private address without running ping" do
    stub_dns("example.com" => "10.0.0.5")
    expect(runner).not_to receive(:call)

    expect(run).to have_attributes(passed: false, error_code: "blocked_target")
  end

  it "raises when ping is not installed" do
    allow(runner).to receive(:call).and_raise(Errno::ENOENT)

    expect { run }.to raise_error(Errno::ENOENT)
  end
end
