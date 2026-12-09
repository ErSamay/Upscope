# This file should ensure the existence of records required to run the application in every environment (production,
# development, test). The code here should be idempotent so that it can be executed at any point in every environment.
# The data can then be loaded with the bin/rails db:seed command (or created alongside the database with db:setup).
#
# Example:
#
#   ["Action", "Comedy", "Drama", "Horror"].each do |genre_name|
#     MovieGenre.find_or_create_by!(name: genre_name)
#   end

# First ActiveAdmin user. Email and password come from .env (see .env.example).
# Runs only in development and does nothing if the user already exists.
if Rails.env.development?
  email = ENV.fetch("ADMIN_EMAIL")
  password = ENV.fetch("ADMIN_PASSWORD")

  AdminUser.find_or_create_by!(email: email) do |admin|
    admin.password = password
    admin.password_confirmation = password
  end
end
