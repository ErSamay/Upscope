json.data @status_pages, partial: "api/v1/status_pages/status_page", as: :status_page
json.partial! "api/v1/shared/meta", pagy: @pagy
