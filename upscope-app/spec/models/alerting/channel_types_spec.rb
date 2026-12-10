require "rails_helper"

RSpec.describe Alerting::ChannelTypes, type: :component do
  it "points at classes that exist, and matches the AlertChannel kinds" do
    described_class.all.each do |type|
      expect(type.sender_class.constantize).to be < Alerting::Channels::Base
      expect(type.secrets_class&.constantize).to be(nil).or(be_a(Class))
      expect(type.url_rule&.constantize).to be(nil).or(be < Alerting::UrlRules::Base)
      expect(I18n.t(type.label_key)).not_to include("translation missing")
    end
    expect(AlertChannel.kinds.keys).to eq(described_class.keys)
    expect(Alerting::Channels.for("slack")).to eq(Alerting::Channels::SlackChannel)
    expect { described_class.find!("sms") }.to raise_error(KeyError)
  end

  it "has a logo or an icon for each kind" do
    described_class.all.each do |type|
      expect(render_inline(Alerting::ChannelIconComponent.new(kind: type.key)).css("svg").size).to eq(1)
    end
  end
end
