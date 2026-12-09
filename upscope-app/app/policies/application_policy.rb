# Pundit base policy. Denies everything by default (spec 003).
class ApplicationPolicy
  attr_reader :context, :record

  def initialize(context, record)
    @context = context
    @record = record
  end

  def index? = false
  def show? = false
  def create? = false
  def new? = create?
  def update? = false
  def edit? = update?
  def destroy? = false

  private

  def role
    context.membership&.role
  end

  def owner?
    role == "owner"
  end

  def admin_or_owner?
    %w[owner admin].include?(role)
  end

  def can_log_in?
    role.present? && role != "notify_only"
  end

  # Every resource defines its own scope.
  class Scope
    def initialize(context, scope)
      @context = context
      @scope = scope
    end

    def resolve
      raise NotImplementedError, "#{self.class} must define #resolve"
    end

    private

    attr_reader :context, :scope
  end
end
