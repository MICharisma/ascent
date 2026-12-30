source "https://rubygems.org"

if ENV["ROLL_CALL_PATH"]
  gem "roll_call", path: ENV.fetch("ROLL_CALL_PATH")
else
  gem "roll_call", git: "https://github.com/MICharisma/roll_call.git", ref: "194e5a621fcc003e94c5e7e98bd3a550344c03c3"
end

gem "in_ear_monitor", git: "https://github.com/MICharisma/in_ear_monitor.git", ref: "8c5234ec4537fd89f16e2b5720b3e33ac128b611"
gem "mcp", "~> 1.6"
gem "terminalwire", "~> 2.0", require: "terminalwire/v2/rails"
ruby "4.1.0"

# Bundle edge Rails instead: gem "rails", github: "rails/rails", branch: "main"
gem "rails", "~> 8.1.4", ">= 8.1.4.1"
# The modern asset pipeline for Rails [https://github.com/rails/propshaft]
gem "propshaft"
# Use postgresql as the database for Active Record
gem "pg", "~> 1.1"
gem "activerecord-postgis-adapter", "~> 11.1"
if ENV["SHARED_RATINGS_PATH"]
  gem "shared-ratings", path: ENV.fetch("SHARED_RATINGS_PATH"), require: [ "shared-ratings", "shared_ratings/engine" ]
else
  gem "shared-ratings", git: "https://github.com/MICharisma/main-character-integration.git", ref: "1024efd85990cb980c97e861cd2defbe9d260ac0", glob: "packages/shared-ratings/*.gemspec", require: [ "shared-ratings", "shared_ratings/engine" ]
end
if ENV["RIZZ_AUTH_PATH"] && !ENV["RIZZ_AUTH_PATH"].empty?
  gem "rizz-auth", path: ENV.fetch("RIZZ_AUTH_PATH")
else
  gem "rizz-auth", git: "https://github.com/MICharisma/main-character-integration.git",
    ref: "72ce12caf426f699d2f995bb6781eb0fd3c98fcb", glob: "packages/rizz-auth/*.gemspec"
end
if ENV["MAIN_CHARACTER_CLIENT_PATH"] && !ENV["MAIN_CHARACTER_CLIENT_PATH"].empty?
  gem "main_character-client", path: ENV.fetch("MAIN_CHARACTER_CLIENT_PATH")
else
  gem "main_character-client", git: "https://github.com/MICharisma/main_character.git", ref: "6d10a752b9cf00f49a2fc870f79e8fc8a24e891f", glob: "clients/main_character-client/*.gemspec"
end

if ENV["ENGAGEMENTS_PATH"]
  gem "engagements", path: ENV.fetch("ENGAGEMENTS_PATH")
else
  gem "engagements", git: "https://github.com/MICharisma/engagements.git", ref: "e2366a8038803655f01e12aa454213c4d0fae267"
end
if ENV["SHOUT_OUTS_PATH"] && !ENV["SHOUT_OUTS_PATH"].empty?
  gem "shout_outs", path: ENV.fetch("SHOUT_OUTS_PATH")
else
  gem "shout_outs", git: "https://github.com/MICharisma/shout_outs.git", ref: "0c4f9f0f67724d649065f70954584b7d513811ea"
end
if ENV["MIXING_BOARD_PATH"] && !ENV["MIXING_BOARD_PATH"].empty?
  gem "mixing_board", path: ENV.fetch("MIXING_BOARD_PATH")
else
  gem "mixing_board", git: "https://github.com/MICharisma/mixing_board.git", ref: "4d4d07d524a0c4031182f82ed3f0b577cc4e591a"
end

if ENV["LOUD_SPEAKING_MODULE_PATH"] && !ENV["LOUD_SPEAKING_MODULE_PATH"].empty?
  gem "loud_speaking_module", path: ENV.fetch("LOUD_SPEAKING_MODULE_PATH")
else
  gem "loud_speaking_module", git: "https://github.com/MICharisma/loud_speaking_module.git", ref: "b53799bf43d7795dd871ffdcfd311b60e6ea8320"
end

if ENV["TIER_LISTS_PATH"] && !ENV["TIER_LISTS_PATH"].empty?
  gem "tier_lists", path: ENV.fetch("TIER_LISTS_PATH")
else
  gem "tier_lists", git: "https://github.com/MICharisma/tier_lists.git", ref: "31e45d77834ebf3f050a9ecdb07054b10419039d"
end
# Use the Puma web server [https://github.com/puma/puma]
gem "puma", ">= 5.0"
# Use JavaScript with ESM import maps [https://github.com/rails/importmap-rails]
gem "importmap-rails"
# Hotwire's SPA-like page accelerator [https://turbo.hotwired.dev]
gem "turbo-rails"
# Hotwire's modest JavaScript framework [https://stimulus.hotwired.dev]
gem "stimulus-rails"
# Use Tailwind CSS [https://github.com/rails/tailwindcss-rails]
gem "tailwindcss-rails"
# Build JSON APIs with ease [https://github.com/rails/jbuilder]
gem "jbuilder"
# Use Phlex for view components [https://github.com/phlex-rb/phlex]
gem "phlex", "~> 3.0"
gem "phlex-rails", "~> 3.0"
# Lucide icons as Phlex components [https://github.com/AliOsm/phlex-icons]
gem "phlex-icons-lucide"
gem "literal"
# Page titles, descriptions, canonical links and link previews [https://github.com/kpumuk/meta-tags]
gem "meta-tags"

# Use Devise for authentication [https://github.com/heartcombo/devise]
gem "devise"
# Sign in with Google through Devise; the CSRF gem makes OmniAuth accept only POST requests with a token
gem "omniauth-google-oauth2", "~> 1.2"
gem "omniauth-rails_csrf_protection", "~> 2.0"

# Authorization [https://github.com/palkan/action_policy]
gem "action_policy"

# Pagination [https://github.com/ddnexus/pagy]
gem "pagy"

# Request, route and query performance tracking with a dashboard [https://github.com/railspulse/rails_pulse]
gem "rails_pulse", "~> 0.5.0"

# Windows does not include zoneinfo files, so bundle the tzinfo-data gem
gem "tzinfo-data", platforms: %i[ windows jruby ]

# Use the database-backed adapters for Rails.cache, Active Job, and Action Cable
gem "solid_cache"
gem "solid_queue"
gem "solid_cable"

# Reduces boot times through caching; required in config/boot.rb
gem "bootsnap", require: false

# Deploy this application anywhere as a Docker container [https://kamal-deploy.org]
gem "kamal", require: false

# Add HTTP asset caching/compression and X-Sendfile acceleration to Puma [https://github.com/basecamp/thruster/]
gem "thruster", require: false

gem "image_processing", "~> 2.0", ">= 2.0.3"
gem "ruby-vips"

group :development, :test do
  # See https://guides.rubyonrails.org/debugging_rails_applications.html#debugging-with-the-debug-gem
  gem "debug", platforms: %i[ mri windows ], require: "debug/prelude"

  gem "rspec-rails"
  gem "shoulda-matchers", "~> 8.0"
  gem "faker"
  gem "oaken", "~> 1.0"
  gem "rails-controller-testing"

  # gem 'claude-on-rails'

  # Static analysis for security vulnerabilities [https://brakemanscanner.org/]
  gem "brakeman", require: false

  # Omakase Ruby styling [https://github.com/rails/rubocop-rails-omakase/]
  gem "rubocop-rails-omakase", require: false
end

gem "factory_bot_rails"

group :development do
  # Use console on exceptions pages [https://github.com/rails/web-console]
  gem "web-console"
end

group :test do
  # Use system testing [https://guides.rubyonrails.org/testing.html#system-testing]
  gem "capybara"
  gem "selenium-webdriver"

  # Code coverage reporting [https://github.com/simplecov-ruby/simplecov]
  gem "simplecov", require: false
  gem "simplecov-html", require: false

  gem "rails-jsdom", "~> 0.5.0"
  gem "insta", "~> 0.3.0", require: false
end

gem "ruby-lsp", "~> 0.26.11"

gem "csv", "~> 3.3"

# Database views as versioned migrations, for the counted mountain ratings [https://github.com/scenic-views/scenic]
gem "scenic", "~> 1.9"
# Median and percentile calculations in ActiveRecord, for results statistics [https://github.com/ankane/active_median]
gem "active_median", "~> 1.0"
# GeoJSON reading for TIGER/Line boundary imports [https://github.com/rgeo/rgeo-geojson]
gem "rgeo-geojson", "~> 2.2"

gem "ahoy_matey", "~> 5.5"

gem "postshiba", git: "https://github.com/postshiba/postshiba-ruby.git", ref: "87c93924549c136c94b0285c8e0ffc7c07c4624c"

gem "stage_direction", git: "https://github.com/MICharisma/stage_direction.git", ref: "913419f4450ea6dd4d1bbb5df6a7aec056116054"
