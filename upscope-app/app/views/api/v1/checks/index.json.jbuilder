json.data @checks, partial: "api/v1/checks/check", as: :check
json.partial! "api/v1/shared/meta", pagy: @pagy
