# Developer tools. Development and test only.
if Rails.env.local?
  namespace :dev do
    # UI gallery (spec 001)
    resource :ui_gallery, only: :show, path: "ui"
  end
end
