require "capybara/cuprite"

# Headless Chrome for system specs. Set HEADFUL=1 to watch the browser.
Capybara.register_driver(:cuprite) do |app|
  Capybara::Cuprite::Driver.new(
    app,
    window_size: [ 1400, 900 ],
    process_timeout: 15,
    headless: !ENV["HEADFUL"]
  )
end

Capybara.javascript_driver = :cuprite

# Icon-only buttons are named by aria-label, so let finders use it.
Capybara.enable_aria_label = true
