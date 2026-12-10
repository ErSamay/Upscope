require "rails_helper"

RSpec.describe Tagging do
  it "is one per tag and monitor" do
    tagging = create(:tagging)

    expect { described_class.create!(tag: tagging.tag, check: tagging.check) }.to raise_error(ActiveRecord::RecordNotUnique)
  end

  it "goes away with the monitor" do
    tagging = create(:tagging)

    expect { Monitoring::DestroyCheck.new(tagging.check).call }.to change(described_class, :count).by(-1)
  end
end
