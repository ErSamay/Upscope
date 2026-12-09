require "rails_helper"

RSpec.describe Monitoring::CheckTypes do
  described_class::ALL.each do |type|
    it "has existing classes, an icon and copy for #{type.key}" do
      expect(type.settings_class.constantize).to be < Check::Settings::Base
      expect(type.checker_class.constantize).to respond_to(:new)
      expect(Ui::IconComponent.svg_for(type.icon)).to include("<svg")
      expect(I18n.t(type.label_key, raise: true)).to be_present
      expect(I18n.t(type.description_key, raise: true)).to be_present
      expect(%i[url host none]).to include(type.target_kind)
      expect(Monitoring::Checkers.for(type.key)).to eq(type.checker_class.constantize)
    end
  end

  it "finds by key and raises for an unknown one" do
    expect(described_class.find(:keyword).key).to eq("keyword")
    expect(described_class.find("ftp")).to be_nil
    expect { described_class.find!("ftp") }.to raise_error(KeyError)
  end

  it "matches the Check kind enum" do
    expect(Check.kinds.keys).to eq(described_class::ALL.map(&:key))
  end
end
