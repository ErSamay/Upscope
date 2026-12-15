json.extract! status_page, :id, :name, :slug
json.public_url StatusPages::Urls.page(status_page)
json.monitor_ids status_page.status_page_checks.map(&:check_id)
