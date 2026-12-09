require "rails_helper"

RSpec.describe Dashboard::Navigation do
  let(:routes) { Rails.application.routes.url_helpers }

  it "starts with the dashboard" do
    expect(described_class::ITEMS.first.key).to eq(:dashboard)
  end

  described_class::ITEMS.each do |item|
    context "with #{item.key}" do
      it "uses a real route helper" do
        expect(routes).to respond_to(item.path_helper)
      end

      it "has a label in the locale file" do
        expect(I18n.exists?(item.label_key, :en)).to be(true)
      end

      it "has an icon file" do
        expect(Rails.root.join("app/assets/images/icons/#{item.icon}.svg")).to exist
      end
    end
  end
end
