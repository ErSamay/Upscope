module Plans
  # A small "Upgrade" link next to a disabled control (spec 031). Gated controls are shown disabled, never hidden.
  class UpgradeHintComponent < ViewComponent::Base
    def initialize(text: nil)
      @text = text
    end

    def call
      tag.p(class: "mt-1 text-xs text-fg-muted", data: { testid: "upgrade-hint" }) do
        safe_join([ @text, link_to(t("plans.upgrade"), helpers.settings_plan_path, class: "font-medium text-primary hover:underline") ].compact, " ")
      end
    end
  end
end
