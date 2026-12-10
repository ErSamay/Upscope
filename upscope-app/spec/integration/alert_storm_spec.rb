require "rails_helper"

# End to end (spec 020): edge case rows 1 and 2, the summary, and the up alert after the storm.
RSpec.describe "Alert storm protection" do # rubocop:disable RSpec/DescribeClass
  let(:t0) { Time.utc(2026, 12, 9, 10) }
  let(:user) { create(:user, :with_account, email: "ops@example.com") }
  let(:account) { user.accounts.sole.tap { it.update!(storm_protection_enabled: true, storm_threshold_value: 5, storm_window_seconds: 300) } }
  let(:channel) { Alerting::EnsureEmailChannel.new(user.memberships.sole).call }
  let(:checks) do
    Array.new(7) do |n|
      create(:check, account: account, name: "web-#{n + 1}").tap { create(:check_alert_channel, check: it, alert_channel: channel) }
    end
  end
  let(:outcome) { Monitoring::Outcome.fail(error_code: "timeout", error_message: "Timed out after 30 seconds") }

  before { ActionMailer::Base.deliveries.clear }

  def go_down(check, at)
    transition = Monitoring::Transition.new(check_id: check.id, from: "verifying", to: "down", at: at, first_failure_at: at)
    travel_to(at) { perform_enqueued_jobs { Monitoring::Hooks.after_transition(transition, outcome) } }
  end

  def recover(check, at)
    transition = Monitoring::Transition.new(check_id: check.id, from: "down", to: "up", at: at, first_failure_at: nil)
    travel_to(at) { perform_enqueued_jobs { Monitoring::Hooks.after_transition(transition, Monitoring::Outcome.pass(response_time_ms: 5)) } }
  end

  def close_storms(at) = travel_to(at) { perform_enqueued_jobs { Alerting::CloseStormsJob.perform_now } }

  def subjects = ActionMailer::Base.deliveries.map(&:subject)

  it "sends four normal alerts, one storm alert, one summary, then normal up alerts" do
    checks.first(4).each_with_index { |check, n| go_down(check, t0 + (n * 20).seconds) }
    expect(subjects).to eq((1..4).map { "[Down] web-#{it} is down" })

    go_down(checks[4], t0 + 90.seconds)
    go_down(checks[5], t0 + 100.seconds)
    go_down(checks[6], t0 + 110.seconds)
    expect(subjects.drop(4)).to eq([ "[Storm] 5 monitors are down" ])
    storm = AlertStorm.sole
    expect(storm.incidents.count).to eq(7)

    checks.first(5).each { recover(it, t0 + 4.minutes) }
    expect(subjects.size).to eq(5)
    expect(Incident.find_by!(check: checks.first).events.alert_suppressed.count).to eq(1)

    close_storms(t0 + 6.minutes)
    expect(storm.reload.ended_at).to be_nil
    close_storms(t0 + 7.minutes + 1.second)
    expect(storm.reload.ended_at).to be_present
    expect(subjects.last).to eq("[Storm over] 5 of 7 monitors are back up")
    expect(ActionMailer::Base.deliveries.last.text_part.body.to_s)
      .to include("7 monitors went down. 5 are back up. 2 are still down: web-6, web-7")

    recover(checks[5], t0 + 20.minutes)
    expect(subjects.last).to eq("[Up] web-6 is back up")
    expect(subjects.size).to eq(7)
  end
end
