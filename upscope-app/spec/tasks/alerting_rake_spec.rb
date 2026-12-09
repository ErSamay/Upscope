require "rails_helper"
require "rake"

RSpec.describe "alerting:backfill_email_channels" do # rubocop:disable RSpec/DescribeClass
  before(:all) { Rails.application.load_tasks if Rake::Task.tasks.empty? } # rubocop:disable RSpec/BeforeAfterAll

  let(:task) { Rake::Task["alerting:backfill_email_channels"] }

  after { task.reenable }

  it "creates missing channels only, notify_only members included" do
    with_channel = create(:membership)
    Alerting::EnsureEmailChannel.new(with_channel).call
    create(:membership, role: "notify_only")
    create(:membership)

    expect { task.invoke }.to output("Created 2 email alert channels.\n").to_stdout
      .and change(AlertChannel, :count).by(2)
    task.reenable
    expect { task.invoke }.to output("Created 0 email alert channels.\n").to_stdout
  end
end
