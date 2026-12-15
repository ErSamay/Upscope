require "rails_helper"

# == Schema Information
#
# Table name: check_pauses
# Database name: primary
#
#  id         :bigint           not null, primary key
#  ended_at   :datetime
#  reason     :string           default("user"), not null
#  started_at :datetime         not null
#  created_at :datetime         not null
#  updated_at :datetime         not null
#  check_id   :bigint           not null
#
# Indexes
#
#  index_check_pauses_on_check_id_and_started_at  (check_id,started_at)
#  index_check_pauses_one_open_per_check          (check_id) UNIQUE WHERE (ended_at IS NULL)
#
# Foreign Keys
#
#  fk_rails_...  (check_id => checks.id) ON DELETE => cascade
#
RSpec.describe CheckPause, type: :model do
  let(:check) { create(:check) }

  it { is_expected.to belong_to(:check) }
  it { is_expected.to validate_presence_of(:started_at) }

  it "allows one open pause per check" do
    create(:check_pause, check: check)

    expect { create(:check_pause, check: check) }.to raise_error(ActiveRecord::RecordNotUnique)
    expect { create(:check_pause, check: check, started_at: 3.hours.ago, ended_at: 2.hours.ago) }.to change(described_class, :count).by(1)
  end

  it "has open and overlapping scopes" do
    range = Time.utc(2026, 12, 1)...Time.utc(2026, 12, 2)
    open = create(:check_pause, check: check, started_at: Time.utc(2026, 11, 30))
    inside = create(:check_pause, check: create(:check), started_at: Time.utc(2026, 12, 1, 5), ended_at: Time.utc(2026, 12, 1, 6))
    create(:check_pause, check: create(:check), started_at: Time.utc(2026, 11, 29), ended_at: Time.utc(2026, 12, 1))

    expect(described_class.open).to eq([ open ])
    expect(described_class.overlapping(range)).to contain_exactly(open, inside)
  end

  it "rejects an end before the start" do
    pause = create(:check_pause, check: check)

    expect { pause.update_columns(ended_at: pause.started_at - 1.second) }.to raise_error(ActiveRecord::StatementInvalid)
  end
end
