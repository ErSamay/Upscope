json.data do
  json.partial! "api/v1/checks/check", check: @check
  json.uptime @uptime&.transform_values { it&.round(3) } if @uptime
end
