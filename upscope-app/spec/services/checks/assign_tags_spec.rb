require "rails_helper"

RSpec.describe Checks::AssignTags do
  let(:account) { create(:account) }

  it "adds a tag to many monitors in one insert, skipping ones at 10 tags" do
    a = create(:check, account: account)
    full = create(:check, account: account, tag_names: (1..10).map { "t#{it}" }.join(","))
    has = create(:check, account: account, tag_names: "eu")

    count = described_class.new(account: account, checks: [ a, full, has ], names: [ "EU" ], replace: false).call

    expect(count).to eq(1)
    expect(a.tags.reload.map(&:name)).to eq([ "eu" ])
    expect(full.tags.reload.size).to eq(10)
  end
end
