module Checks
  # The monitors list in sections by group (spec 025): a header row per group with its name, count and a status
  # summary ("1 down, 3 up") from the rows already loaded, then its rows. Groups in their order, "No group" last.
  # Groups without monitors in the list are left out. Rows are the list's own partial, so live updates still work.
  # A header's button folds its rows (checks--group-toggle).
  class GroupedListComponent < ViewComponent::Base
    SUMMARY_ORDER = %w[down verifying up maintenance paused pending].freeze

    Section = Data.define(:group, :checks)

    def initialize(checks:, groups:, uptimes:, return_to:, columns:)
      @checks = checks
      @groups = groups
      @uptimes = uptimes
      @return_to = return_to
      @columns = columns
    end

    def sections
      by_group = @checks.group_by(&:check_group_id)
      list = @groups.filter_map { |group| by_group[group.id] && Section.new(group: group, checks: by_group[group.id]) }
      list << Section.new(group: nil, checks: by_group[nil]) if by_group[nil]
      list
    end

    def summary(checks)
      counts = checks.map(&:status).tally
      SUMMARY_ORDER.filter_map { |status| "#{counts[status]} #{t("ui.status.#{status}").downcase}" if counts[status] }.join(", ")
    end

    def call
      safe_join(sections.map { |section| section_html(section) })
    end

    private

    def section_html(section)
      rows = render(partial: "dashboard/checks/check", collection: section.checks, locals: { uptimes: @uptimes, return_to: @return_to })
      safe_join([ header_html(section), rows ])
    end

    def header_html(section)
      tag.tr(data: { "checks--group-toggle-target": "header", testid: "group-header" }, class: "bg-surface-raised/40") do
        tag.td(colspan: @columns, class: "px-5 py-2") do
          tag.button(type: "button", class: "flex w-full items-center gap-3 text-left text-sm", aria: { expanded: true },
                     data: { action: "checks--group-toggle#toggle" }) { header_parts(section) }
        end
      end
    end

    def header_parts(section)
      safe_join([
        render(Ui::IconComponent.new(name: "chevron-down", size: 16, class_name: "text-fg-muted transition-transform")),
        tag.span(section.group&.name || t("dashboard.checks.groups.none"), class: "font-semibold text-fg"),
        tag.span(section.checks.size, class: "text-fg-muted"),
        tag.span(summary(section.checks), class: "ml-auto text-xs text-fg-muted", data: { testid: "group-summary" })
      ], " ")
    end
  end
end
