require "rails_helper"

RSpec.describe Tag do
  it "stores names lowercase, so Critical and critical are one tag" do
    tag = create(:tag, name: " Critical ")

    expect(tag.name).to eq("critical")
    expect(build(:tag, account: tag.account, name: "CRITICAL").tap(&:valid?).errors[:name]).to eq([ "already exists" ])
    expect(build(:tag, name: "critical")).to be_valid
  end

  it "allows a safe character set up to 30 characters" do
    expect(build(:tag, name: "eu-west_1.prod 2")).to be_valid
    expect(build(:tag, name: "<script>")).not_to be_valid
    expect(build(:tag, name: "a" * 31)).not_to be_valid
  end

  it "gets the same color for the same name" do
    expect(create(:tag, name: "eu").color).to eq(described_class.color_for("eu"))
    expect(described_class::COLORS).to include(described_class.color_for("anything"))
    expect(build(:tag, color: "neon")).not_to be_valid
  end

  it "goes away from monitors when deleted" do
    tagging = create(:tagging)

    expect { tagging.tag.destroy! }.to change(Tagging, :count).by(-1)
  end
end
