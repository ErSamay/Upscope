require "rails_helper"

RSpec.describe Monitoring::Ping::Runner do
  it "returns the exit status, output and time" do
    result = described_class.new.call([ "echo", "time=5 ms" ], timeout: 5)

    expect(result).to include(exit_status: 0, output: "time=5 ms\n")
    expect(result[:elapsed_ms]).to be >= 0
  end

  it "returns a non-zero exit status" do
    expect(described_class.new.call([ "false" ], timeout: 5)).to include(exit_status: 1)
  end

  it "kills a command that runs too long" do
    stub_const("#{described_class}::GRACE_SECONDS", 0)
    started = Process.clock_gettime(Process::CLOCK_MONOTONIC)

    expect(described_class.new.call([ "sleep", "30" ], timeout: 1)).to eq(:timeout)
    expect(Process.clock_gettime(Process::CLOCK_MONOTONIC) - started).to be < 5
  end

  it "caps the output" do
    result = described_class.new.call([ "head", "-c", "10000", "/dev/zero" ], timeout: 5)

    expect(result[:output].bytesize).to eq(4096)
  end

  it "raises when the binary is missing" do
    expect { described_class.new.call([ "no-such-ping-binary" ], timeout: 1) }.to raise_error(Errno::ENOENT)
  end
end
