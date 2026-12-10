module Accounts
  # Deletes a workspace and everything in it (spec 027). Database cascades remove the rest; raw check_results
  # rows age out on their own (spec 005). Jobs for checks that are gone discard themselves (spec 005).
  class DestroyAccountJob < ApplicationJob
    queue_as :maintenance

    def perform(account_id)
      Account.find_by(id: account_id)&.destroy!
    end
  end
end
