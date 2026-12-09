require "rails_helper"

RSpec.describe Monitoring::Ping::Parser do
  it "reads Linux output" do
    output = "PING 93.184.215.14 (93.184.215.14) 56(84) bytes of data.\n64 bytes from 93.184.215.14: icmp_seq=1 ttl=56 time=12.6 ms\n"

    expect(described_class.round_trip_ms(output)).to eq(13)
  end

  it "reads macOS output" do
    output = "PING 8.8.8.8 (8.8.8.8): 56 data bytes\n64 bytes from 8.8.8.8: icmp_seq=0 ttl=118 time=22.457 ms\n"

    expect(described_class.round_trip_ms(output)).to eq(22)
  end

  it "counts time<1 ms as 1" do
    expect(described_class.round_trip_ms("64 bytes from 127.0.0.1: icmp_seq=1 ttl=64 time<1 ms")).to eq(1)
  end

  it "is nil without a time" do
    expect(described_class.round_trip_ms("1 packets transmitted, 0 packets received, 100.0% packet loss")).to be_nil
    expect(described_class.round_trip_ms(nil)).to be_nil
  end
end
