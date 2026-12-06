# frozen_string_literal: true

# Names the lab database the app is reading in development, so a scenario is never mistaken for
# the default data. See bin/lab.
class Views::Components::LabBanner < Views::ApplicationView
  def view_template
    return unless lab

    aside(class: "lab-banner", aria: { label: "Lab database" }) do
      strong(class: "lab-banner-profile") { "Lab: #{lab['profile'] || database.delete_prefix(Ascent::Lab::Manager::LAB_DB_PREFIX)}" }
      span(class: "lab-banner-detail") { [ ("seed #{lab['seed']}" if lab["seed"]), database ].compact.join(" · ") }
      code(class: "lab-banner-command") { "bin/lab use default" }
    end
  end

  private

  def lab
    return @lab if defined?(@lab)

    @lab = (comment if Rails.env.development? && database.match?(Ascent::Lab::Manager::LAB_DB_PATTERN))
  end

  def database
    ActiveRecord::Base.connection_db_config.database
  end

  def comment
    raw = ActiveRecord::Base.connection.select_value(
      "SELECT shobj_description(oid, 'pg_database') FROM pg_database WHERE datname = current_database()"
    )
    JSON.parse(raw.to_s)
  rescue JSON::ParserError
    {}
  end
end
