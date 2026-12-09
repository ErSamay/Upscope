require "rails_helper"

RSpec.describe Monitoring::CreateResultPartitions do
  def partitions
    CheckResult.connection.select_values(<<~SQL)
      SELECT child.relname FROM pg_inherits
      JOIN pg_class parent ON parent.oid = pg_inherits.inhparent
      JOIN pg_class child ON child.oid = pg_inherits.inhrelid
      WHERE parent.relname = 'check_results'
    SQL
  end

  it "creates missing months ahead and is safe to run twice" do
    travel_to Time.utc(2027, 5, 31, 23, 0) do
      names = described_class.new.call
      expect(names).to eq(%w[check_results_2027_05 check_results_2027_06 check_results_2027_07])

      expect { described_class.new.call }.not_to raise_error
      expect(partitions).to include(*names)
    end
  end

  it "makes a row in the new month insertable" do
    travel_to Time.utc(2027, 8, 1) do
      described_class.new.call
      check = create(:check)

      expect {
        CheckResult.insert!({ check_id: check.id, checked_at: Time.utc(2027, 9, 15), passed: true })
      }.to change(CheckResult, :count).by(1)
    end
  end

  it "is run daily by a job on the maintenance queue" do
    expect(Monitoring::CreateResultPartitionsJob.new.queue_name).to eq("maintenance")
    expect_any_instance_of(described_class).to receive(:call)

    Monitoring::CreateResultPartitionsJob.perform_now
  end
end
