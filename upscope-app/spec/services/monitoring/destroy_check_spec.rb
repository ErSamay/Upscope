require "rails_helper"

RSpec.describe Monitoring::DestroyCheck do
  it "removes the check" do
    check = create(:check)

    expect { described_class.new(check).call }.to change(Check, :count).by(-1)
    expect(Check.exists?(check.id)).to be(false)
  end
end
