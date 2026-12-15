json.meta do
  json.page pagy.page
  json.per_page pagy.limit
  json.total pagy.count
  json.next_page pagy.next
end
