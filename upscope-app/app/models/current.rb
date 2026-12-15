# Per-request state, set in Dashboard::BaseController. Rails resets it after each request.
# Jobs never read it (spec 000 section 5).
class Current < ActiveSupport::CurrentAttributes
  attribute :user, :account, :membership, :api_key
end
