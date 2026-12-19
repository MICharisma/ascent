output_buffer << Phlex::HTML.render_in(self) do |html|
  set_meta_tags title: title, noindex: true
  content_for :authentication_page, "true"
  html.div(class: "auth-shell") do
    html.aside(class: "auth-story", "aria-label": "About Ascent") do
      concat link_to "MICharisma", "https://micharisma.com", class: "auth-family"
      html.div(class: "auth-story-copy") do
        html.p(class: "auth-eyebrow") { "A little more say." }
        html.h2 do
          html.plain "More than"
          html.br
          html.plain "one vote."
        end
        html.p { "Explore candidates, compare ideas, and build your ballot." }
      end
      html.div(class: "auth-landscape", "aria-hidden": "true") { html.render Views::Components::BrandMark.new }
      html.p(class: "auth-story-footer") { "Ascent · A MICharisma app" }
    end
    html.section(class: "auth-card", "aria-labelledby": "auth-title") do
      html.header(class: "auth-heading") do
        html.p(class: "auth-eyebrow") { "Your Ascent account" }
        html.h1(id: "auth-title") { title }
        html.p { description }
      end
      concat yield
    end
  end
  html.p(class: "auth-credit") do
    html.plain "Made by "
    concat link_to "MICharisma", "https://micharisma.com"
  end
end
