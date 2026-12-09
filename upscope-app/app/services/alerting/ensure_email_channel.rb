module Alerting
  # Finds or creates the email alert channel of a membership, and keeps its name in step with the
  # user's current email (spec 007). Safe to repeat and safe under a race (unique index).
  class EnsureEmailChannel
    def initialize(membership)
      @membership = membership
    end

    def call
      channel = @membership.email_alert_channel || create
      channel.update!(name: email) if channel.name != email
      channel
    end

    private

    def create
      AlertChannel.create!(account_id: @membership.account_id, membership: @membership, kind: :email, name: email)
    rescue ActiveRecord::RecordNotUnique
      @membership.reload.email_alert_channel
    end

    def email
      @membership.user.email
    end
  end
end
