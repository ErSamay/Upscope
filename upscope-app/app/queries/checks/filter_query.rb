module Checks
  # Search, filters and sort for the monitors list (spec 009). Unknown values are ignored.
  # Spec 025 adds group_id ("none" for ungrouped) and tag_id. Ids only narrow the account's own scope.
  class FilterQuery
    SORTS = %w[name status last_checked created].freeze
    Q_LIMIT = 100
    # coalesce: a heartbeat has no target, and `x || NULL` is NULL (spec 014). Uses index_checks_on_search_null_safe.
    SEARCH = "(lower(checks.name) || ' ' || lower(coalesce(checks.target, ''))) LIKE ?".freeze
    STATUS_ORDER = <<~SQL.squish.freeze
      CASE checks.status WHEN 'down' THEN 0 WHEN 'verifying' THEN 1 WHEN 'pending' THEN 2
      WHEN 'up' THEN 3 WHEN 'paused' THEN 4 WHEN 'maintenance' THEN 5 ELSE 6 END
    SQL

    def self.normalize(params)
      {
        q: params[:q].to_s.strip.first(Q_LIMIT).presence,
        status: params[:status].presence_in(Check.statuses.keys),
        kind: params[:kind].presence_in(Check.kinds.keys),
        group_id: params[:group_id] == "none" ? "none" : Integer(params[:group_id].to_s, exception: false),
        tag_id: Integer(params[:tag_id].to_s, exception: false),
        sort: params[:sort].presence_in(SORTS) || "name"
      }
    end

    def initialize(scope, params)
      @scope = scope
      @filters = self.class.normalize(params)
    end

    attr_reader :filters

    def filtered?
      @filters.slice(:q, :status, :kind, :group_id, :tag_id).values.any?
    end

    def call
      scope = @scope
      scope = scope.where(SEARCH, "%#{ActiveRecord::Base.sanitize_sql_like(@filters[:q].downcase)}%") if @filters[:q]
      scope = scope.where(status: @filters[:status]) if @filters[:status]
      scope = scope.where(kind: @filters[:kind]) if @filters[:kind]
      scope = scope.where(check_group_id: @filters[:group_id] == "none" ? nil : @filters[:group_id]) if @filters[:group_id]
      scope = scope.where(id: Tagging.where(tag_id: @filters[:tag_id]).select(:check_id)) if @filters[:tag_id]
      sorted(scope)
    end

    private

    def sorted(scope)
      case @filters[:sort]
      when "status" then scope.order(Arel.sql(STATUS_ORDER)).order(Arel.sql("lower(checks.name)"), :id)
      when "last_checked" then scope.order(Arel.sql("checks.last_checked_at DESC NULLS LAST"), :id)
      when "created" then scope.order(created_at: :desc, id: :desc)
      else scope.order(Arel.sql("lower(checks.name)"), :id)
      end
    end
  end
end
