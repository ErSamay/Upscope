class StatusPage
  # Plan features of a status page (spec 031). Turning a gated setting on needs the feature. What is already on stays:
  # password protection keeps working after a downgrade, because removing it would make a private page public.
  # After a downgrade the custom domain stops serving, branding shows again and sign-ups stop.
  module PlanFeatures
    extend ActiveSupport::Concern

    included do
      validate :plan_features, if: :account
    end

    def custom_domain_live?
      domain_verified? && account.plan_gate.feature?(:custom_domain)
    end

    def branding_shown?
      show_branding || !account.plan_gate.feature?(:remove_branding)
    end

    def subscriptions_open?
      subscriptions_enabled && account.plan_gate.feature?(:subscribers)
    end

    private

    def plan_features
      gate = account.plan_gate
      errors.add(:custom_domain, :plan_feature) if custom_domain.present? && custom_domain_changed? && !gate.feature?(:custom_domain)
      errors.add(:show_branding, :plan_feature) if !show_branding && show_branding_changed? && !gate.feature?(:remove_branding)
      errors.add(:password_enabled, :plan_feature) if password_enabled && password_enabled_changed? && !gate.feature?(:status_page_password)
      return unless persisted? && subscriptions_enabled && subscriptions_enabled_changed? && !gate.feature?(:subscribers)

      errors.add(:subscriptions_enabled, :plan_feature)
    end
  end
end
