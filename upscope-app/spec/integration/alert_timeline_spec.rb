require "rails_helper"

# End to end (spec 019): the edge cases table rows 1, 2 and 3, with time moving and jobs running when due.
RSpec.describe "Alert delay and repeat timeline" do # rubocop:disable RSpec/DescribeClass
  let(:t0) { Time.utc(2026, 12, 9, 10) }
  let(:user) { create(:user, :with_account, email: "ops@example.com") }
  let(:check) { create(:check, account: user.accounts.sole, name: "Shop") }
  let(:channel) { Alerting::EnsureEmailChannel.new(user.memberships.sole).call }
  let(:outcome) { Monitoring::Outcome.fail(error_code: "timeout", error_message: "Timed out after 30 seconds") }

  before { ActionMailer::Base.deliveries.clear }

  def rule(delay: 0, repeat: 0)
    create(:check_alert_channel, check: check, alert_channel: channel, delay_minutes: delay, repeat_minutes: repeat)
  end

  def transition(to, at)
    from = to == "down" ? "verifying" : "down"
    Monitoring::Transition.new(check_id: check.id, from: from, to: to, at: at, first_failure_at: (at - 1.minute if to == "down"))
  end

  def at(time, &) = travel_to(time, &)

  def go_down(time)
    @now = time
    at(time) { Monitoring::Hooks.after_transition(transition("down", time), outcome) }
  end

  def recover(time)
    @now = time
    at(time) { Monitoring::Hooks.after_transition(transition("up", time), Monitoring::Outcome.pass(response_time_ms: 5)) }
  end

  # Moves time to each next due job and runs it (and what it enqueues), until `limit`.
  def run_jobs_until(limit)
    loop do
      due = enqueued_jobs.map { it[:at] ? Time.zone.at(it[:at]) : @now }.min
      break if due.nil? || due > limit

      @now = [ due, @now ].max
      at(@now) { perform_enqueued_jobs(at: @now) }
    end
    @now = limit
  end

  def subjects = ActionMailer::Base.deliveries.map(&:subject)

  def timeline = Incident.sole.events.order(:occurred_at, :id).pluck(:kind)

  it "row 1: a 2 minute outage with a 5 minute delay alerts nobody and shows the cancel" do
    rule(delay: 5)

    go_down(t0)
    run_jobs_until(t0 + 1.minute)
    recover(t0 + 2.minutes)
    run_jobs_until(t0 + 10.minutes)

    expect(subjects).to eq([])
    expect(timeline).to eq(%w[opened alert_delayed resolved alert_cancelled])
    expect(AlertDelivery.order(:id).pluck(:event, :status)).to eq([ %w[down cancelled], %w[up skipped] ])
  end

  it "row 2: a 20 minute outage with delay 5 and repeat 10 alerts at 5, reminds at 15 and sends up at 20" do
    rule(delay: 5, repeat: 10)

    go_down(t0)
    run_jobs_until(t0 + 4.minutes)
    expect(subjects).to eq([])
    run_jobs_until(t0 + 5.minutes)
    expect(subjects).to eq([ "[Down] Shop is down" ])
    run_jobs_until(t0 + 15.minutes)
    expect(subjects.last).to eq("[Down] Still down: Shop (for 16m)")
    recover(t0 + 20.minutes)
    run_jobs_until(t0 + 30.minutes)

    expect(subjects).to eq([ "[Down] Shop is down", "[Down] Still down: Shop (for 16m)", "[Up] Shop is back up" ])
    expect(timeline).to eq(%w[opened alert_delayed alert_sent alert_sent resolved alert_sent])
  end

  it "row 3: a 3 day outage repeating every 5 minutes sends 48 reminders, then the up alert" do
    rule(repeat: 5)

    go_down(t0)
    run_jobs_until(t0 + 3.days)
    recover(t0 + 3.days)
    run_jobs_until(t0 + 3.days + 1.minute)

    expect(subjects.count { it.start_with?("[Down] Still down") }).to eq(48)
    expect(subjects.first).to eq("[Down] Shop is down")
    expect(subjects.last).to eq("[Up] Shop is back up")
    expect(AlertDelivery.where(event: "down").maximum(:sequence)).to eq(48)
  end
end
