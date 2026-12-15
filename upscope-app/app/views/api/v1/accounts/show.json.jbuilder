json.data do
  json.extract! @account, :id, :name, :timezone
  json.plan "free"
  json.usage do
    json.monitors @account.checks.count
    json.status_pages @account.status_pages.count
    json.members @account.memberships.count
  end
end
