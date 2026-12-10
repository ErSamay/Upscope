module StatusPages
  # Everything a public status page shows (spec 021), with a fixed number of queries:
  # rows with their checks (1 with preload), uptime (2), past incidents (1), maintenance windows (1, spec 024).
  # Only public data leaves this class: display names, statuses, uptime and incident times.
  class PublicView
    DAYS = 90
    INCIDENT_DAYS = 14
    INCIDENT_LIMIT = 20

    Service = Data.define(:name, :status, :days, :uptime, :group_id)
    # Spec 025: a group of services; name is nil for the ungrouped ones, shown last without a title.
    Section = Data.define(:name, :services)
    PastIncident = Data.define(:name, :started_at, :resolved_at, :duration_seconds)
    UpcomingMaintenance = Data.define(:name, :starts_at, :ends_at)
    MAINTENANCE_DAYS = 7

    attr_reader :page, :updated_at

    def initialize(page, now: Time.current)
      @page = page
      @now = now
      @updated_at = now
    end

    def services
      @services ||= begin
        uptime = Checks::BulkDailyUptimeQuery.new.call(rows.map(&:check), days: DAYS, now: @now)
        rows.map do |row|
          data = uptime.fetch(row.check_id)
          Service.new(name: row.public_name, status: ServiceStatus.call(row.check.status), days: data[:days], uptime: data[:percent],
                      group_id: row.check.check_group_id)
        end
      end
    end

    # Sections in group order when the page shows groups (spec 025), else one untitled section.
    # Services keep their page order inside each section. One query for the groups.
    def sections
      return [ Section.new(name: nil, services: services) ] unless page.show_groups

      by_group = services.group_by(&:group_id)
      groups = CheckGroup.where(id: by_group.keys.compact).ordered.to_a
      list = groups.map { |group| Section.new(name: group.name, services: by_group[group.id]) }
      list << Section.new(name: nil, services: by_group[nil]) if by_group[nil]
      list
    end

    def overall
      OverallStatus.call(rows.map { it.check.status })
    end

    # Newest first, at most INCIDENT_LIMIT, overlapping the last INCIDENT_DAYS days.
    def incidents
      @incidents ||= begin
        names = rows.to_h { [ it.check_id, it.public_name ] }
        window = (@now - INCIDENT_DAYS.days)...@now
        Incident.where(check_id: names.keys).overlapping(window).recent_first.limit(INCIDENT_LIMIT)
                .select(:id, :check_id, :started_at, :resolved_at).map do |incident|
          PastIncident.new(name: names.fetch(incident.check_id), started_at: incident.started_at, resolved_at: incident.resolved_at,
                           duration_seconds: incident.duration_seconds(now: @now))
        end
      end
    end

    # Occurrences in the next 7 days (and any running now) of enabled windows that cover a monitor on the page.
    def upcoming_maintenance
      @upcoming_maintenance ||= begin
        check_ids = rows.map(&:check_id)
        windows = check_ids.empty? ? [] : MaintenanceWindow.enabled.where(account_id: page.account_id)
                                                           .where("applies_to_all OR id IN (?)",
                                                                  MaintenanceWindowCheck.where(check_id: check_ids).select(:maintenance_window_id))
                                                           .to_a
        windows.flat_map do |window|
          window.schedule.next_occurrences(from: @now, count: 50, starting_before: @now + MAINTENANCE_DAYS.days).map do |range|
            UpcomingMaintenance.new(name: window.name, starts_at: range.begin, ends_at: range.end)
          end
        end.sort_by(&:starts_at)
      end
    end

    private

    def rows
      @rows ||= page.status_page_checks.includes(:check).to_a
    end
  end
end
