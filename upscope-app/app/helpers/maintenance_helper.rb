# Text for maintenance windows (spec 024): the schedule summary and the next occurrence, in the window's time zone.
module MaintenanceHelper
  def maintenance_schedule_summary(window)
    time = window.start_time&.strftime("%H:%M")
    length = Incidents::DurationLabel.call(window.duration_minutes.to_i * 60)
    when_text = case window.kind
    when "once" then t("maintenance.summary.once", date: l(window.starts_on, format: :expiry))
    when "daily" then t("maintenance.summary.daily")
    when "weekly" then t("maintenance.summary.weekly", days: window.weekdays.map { t("date.day_names")[it] }.to_sentence)
    when "monthly" then t("maintenance.summary.monthly", day: window.day_of_month)
    end
    t("maintenance.summary.line", when: when_text, time: time, length: length, zone: window.time_zone)
  end

  # "Active now until 04:00", "Next: Sun, Dec 13, 02:00 to 04:00 IST", "Ended" or nothing when disabled.
  def maintenance_next_text(window, state, now: Time.current)
    case state
    when :active
      t("maintenance.next.active", time: window.schedule.occurrence_at(now).end.in_time_zone(window.zone).strftime("%H:%M %Z"))
    when :scheduled
      range = window.schedule.next_occurrences(from: now, count: 1).first
      t("maintenance.next.scheduled", start: range.begin.in_time_zone(window.zone).strftime("%a, %b %-d, %H:%M"),
                                      end: range.end.in_time_zone(window.zone).strftime("%H:%M %Z"))
    when :ended then t("maintenance.next.ended")
    end
  end

  def maintenance_state_tone(state)
    { active: :info, scheduled: :up, disabled: :neutral, ended: :neutral }.fetch(state)
  end

  # IANA names with their UTC offset, plus the current value if it is not in the list.
  def maintenance_time_zone_choices(current)
    zones = ActiveSupport::TimeZone.all.uniq { it.tzinfo.name }.map { [ "(GMT#{it.formatted_offset}) #{it.tzinfo.name}", it.tzinfo.name ] }
    zones.unshift([ current, current ]) if current.present? && zones.none? { it[1] == current }
    zones
  end
end
