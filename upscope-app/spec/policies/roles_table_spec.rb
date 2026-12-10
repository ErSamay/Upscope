require "rails_helper"

# Every policy against the roles table of spec 026, one describe per policy.
EDITORS = %w[owner admin member].freeze
MANAGERS = %w[owner admin].freeze

RSpec.describe CheckPolicy do
  let(:account) { create(:account) }
  let(:record) { create(:check, account: account) }

  it_behaves_like "role permissions", actions: %i[index? show? create? update? destroy? pause? resume?], allowed: EDITORS
end

RSpec.describe IncidentPolicy do
  let(:account) { create(:account) }
  let(:record) { create(:incident, check: create(:check, account: account)) }

  it_behaves_like "role permissions", actions: %i[index? show?], allowed: EDITORS
end

RSpec.describe StatusPagePolicy do
  let(:account) { create(:account) }
  let(:record) { create(:status_page, account: account) }

  it_behaves_like "role permissions", actions: %i[index? create? update? destroy?], allowed: EDITORS
end

RSpec.describe MaintenanceWindowPolicy do
  let(:account) { create(:account) }
  let(:record) { create(:maintenance_window, account: account) }

  it_behaves_like "role permissions", actions: %i[index? create? update? destroy?], allowed: EDITORS
end

RSpec.describe CheckGroupPolicy do
  let(:account) { create(:account) }
  let(:record) { create(:check_group, account: account) }

  it_behaves_like "role permissions", actions: %i[index? create? update? destroy?], allowed: EDITORS
end

RSpec.describe TagPolicy do
  let(:account) { create(:account) }
  let(:record) { create(:tag, account: account) }

  it_behaves_like "role permissions", actions: %i[index? update? destroy?], allowed: EDITORS
end

RSpec.describe AlertChannelPolicy do
  let(:account) { create(:account) }
  let(:record) { create(:alert_channel, :chat, :slack, account: account) }

  it_behaves_like "role permissions", actions: %i[index? create? update? destroy?], allowed: MANAGERS
end

RSpec.describe StormProtectionPolicy do
  let(:account) { create(:account) }
  let(:record) { account }

  it_behaves_like "role permissions", actions: %i[show? update?], allowed: MANAGERS
end

RSpec.describe StatusPageSubscriberPolicy do
  let(:account) { create(:account) }
  let(:record) { create(:status_page, account: account) } # the policy takes the page (spec 023)

  it_behaves_like "role permissions", actions: %i[index? destroy?], allowed: MANAGERS
end

RSpec.describe InvitationPolicy do
  let(:account) { create(:account) }
  let(:record) { create(:invitation, account: account) }

  it_behaves_like "role permissions", actions: %i[create? destroy? resend?], allowed: MANAGERS
end

RSpec.describe HomePolicy do
  let(:account) { create(:account) }
  let(:record) { :home }

  it_behaves_like "role permissions", actions: %i[show?], allowed: EDITORS
end
