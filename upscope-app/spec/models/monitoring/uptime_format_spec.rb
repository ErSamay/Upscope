require "rails_helper"

RSpec.describe Monitoring::UptimeFormat do
  {
    nil => "No data", 100 => "100%", 100.0 => "100%", 99.9996 => "99.999%", 99.99996 => "99.999%",
    99.9 => "99.900%", 99.931 => "99.931%", 0 => "0.000%", 12.3456 => "12.345%"
  }.each do |value, text|
    it "shows #{value.inspect} as #{text}" do
      expect(described_class.call(value)).to eq(text)
    end
  end

  it "picks colors by threshold" do
    expect([ 100, 99.9, 99.89, 99, 98.99, nil ].map { |value| described_class.text_color(value) })
      .to eq(%w[text-up text-up text-warn text-warn text-down text-fg-muted])
    expect([ 99.95, 99.5, 50, nil ].map { |value| described_class.bar_color(value) })
      .to eq(%w[bg-up bg-warn bg-down bg-idle/40])
  end
end
