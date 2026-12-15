module Plans
  # The plan name in the sidebar footer, with "Upgrade" unless on the top plan (spec 031).
  class BadgeComponent < ViewComponent::Base
    def initialize(account:)
      @plan = account.plan_gate.plan
    end

    def call
      tag.div(class: "flex items-center justify-between gap-2 px-6 py-2 text-xs", data: { testid: "plan-badge" }) do
        safe_join([ render(Ui::BadgeComponent.new(label: @plan.name, tone: :primary)), upgrade_link ].compact)
      end
    end

    private

    def upgrade_link
      return if @plan.key == Catalog.all.last.key

      link_to t("plans.upgrade"), helpers.settings_plan_path, class: "font-medium text-primary hover:underline"
    end
  end
end
