# Subscribers of a status page (spec 023): emails of the public, so only owners and admins see or remove them.
# The record is the status page, already loaded through Current.account.
class StatusPageSubscriberPolicy < ApplicationPolicy
  def index? = admin_or_owner? && in_account?
  def destroy? = admin_or_owner? && in_account?

  private

  def in_account?
    context.account.present? && record.account_id == context.account.id
  end
end
