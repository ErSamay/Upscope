require "rails_helper"

RSpec.describe Monitoring::ScheduleDueChecksJob do
  it "runs on the default queue" do
    expect(described_class.new.queue_name).to eq("default")
  end

  it "enqueues one RunCheckJob per due check" do
    due = create_list(:check, 2, next_check_at: 1.minute.ago)
    create(:check, next_check_at: 1.hour.from_now)

    described_class.perform_now

    enqueued = enqueued_jobs.select { |job| job["job_class"] == "Monitoring::RunCheckJob" }
    expect(enqueued.map { |job| job["arguments"].first }).to match_array(due.map(&:id))
    expect(enqueued.map { |job| job["queue_name"] }.uniq).to eq([ "checks" ])
  end

  it "claims in batches until a batch is short" do
    stub_const("#{described_class}::BATCH_SIZE", 2)
    create_list(:check, 5, next_check_at: 1.minute.ago)

    described_class.perform_now

    expect(enqueued_jobs.count { |job| job["job_class"] == "Monitoring::RunCheckJob" }).to eq(5)
  end

  it "stops after MAX_BATCHES" do
    stub_const("#{described_class}::BATCH_SIZE", 1)
    stub_const("#{described_class}::MAX_BATCHES", 2)
    create_list(:check, 4, next_check_at: 1.minute.ago)

    described_class.perform_now

    expect(enqueued_jobs.count { |job| job["job_class"] == "Monitoring::RunCheckJob" }).to eq(2)
  end
end
