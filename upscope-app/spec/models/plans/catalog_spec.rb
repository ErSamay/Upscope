require "rails_helper"

RSpec.describe Plans::Catalog do
  it "loads every plan with every limit and only known features, in order" do
    expect(described_class.keys).to eq(%w[free starter team business])
    expect(described_class.all.map(&:position)).to eq([ 0, 1, 2, 3 ])
    described_class.all.each do |plan|
      expect(plan.limits.keys).to match_array(described_class::LIMITS)
      expect(plan.features - described_class::FEATURES).to be_empty
    end
    expect(described_class.default.key).to eq("free")
  end

  it "prices a year at 20% below 12 months" do
    described_class.all.each { |plan| expect(plan.yearly_price_cents).to eq((plan.monthly_price_cents * 12 * 0.8).round) }
  end

  it "has a label for every limit and feature" do
    (described_class::LIMITS + described_class::FEATURES).each do |key|
      expect(I18n.exists?("plans.labels.#{key}", :en)).to be(true), "missing plans.labels.#{key}"
    end
  end

  it "fails loudly on unknown names" do
    plan = described_class.find!("team")
    expect(plan.limit(:monitors)).to eq(100)
    expect(plan.feature?(:sla_policies)).to be(true)
    expect { plan.limit(:nope) }.to raise_error(KeyError)
    expect { plan.feature?(:nope) }.to raise_error(KeyError)
    expect { described_class.find!("gold") }.to raise_error(KeyError)
    expect(described_class.keys_with(:sla_policies)).to eq(%w[team business])
  end

  it "knows every plan key the database and seeds use" do
    expect(described_class.keys).to include(Account.column_defaults["plan_key"])
    expect(Account.new(name: "x", timezone: "Etc/UTC", plan_key: "gold")).not_to be_valid
  end
end
