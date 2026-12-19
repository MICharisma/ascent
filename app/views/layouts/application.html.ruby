output_buffer << Phlex::HTML.render_in(self) do |html|
  html.doctype
  html.html do
    html.head do
      concat(page_meta_tags)
      html.meta(name: "viewport", content: "width=device-width,initial-scale=1")
      html.meta(name: "apple-mobile-web-app-capable", content: "yes")
      html.meta(name: "mobile-web-app-capable", content: "yes")
      concat(csrf_meta_tags)
      concat(csp_meta_tag)
      html.meta(name: "view-transition", content: "same-origin")
      html.meta(name: "ascent-analytics", content: analytics_context.to_json)
      concat(yield :head)

      html.link(rel: "icon", href: "/icon.png", type: "image/png")
      html.link(rel: "icon", href: "/icon.svg", type: "image/svg+xml")
      html.link(rel: "apple-touch-icon", href: "/icon.png")
      concat(load_google_fonts)

      if Rails.env.development?
        tailwind_build = Rails.root.join("app/assets/builds/tailwind.css")
        version = tailwind_build.exist? ? tailwind_build.mtime.to_i : Time.now.to_i
        html.link(rel: "stylesheet", href: "/dev-assets/tailwind.css?v=#{version}", data: { turbo_track: "reload" })
      else
        concat(stylesheet_link_tag("tailwind", "data-turbo-track": "reload"))
      end
      concat(stylesheet_link_tag("shout_outs/feed", "shout_outs/effects", "mixing_board_theme", "engagements", "data-turbo-track": "reload"))
      concat(javascript_importmap_tags)
      concat(umami_tracker)
    end

    authentication_page = content_for?(:authentication_page)
    html.body(class: ("auth-page" if authentication_page), data: {
      controller: "butterfly",
      butterfly_level_value: controller_name,
      butterfly_enabled_value: (!authentication_page).to_s,
      butterfly_log_level_value: "debug"
    }) do
      if authentication_page
        html.header(class: "auth-header") do
          html.a(href: root_path, class: "auth-product", aria: { label: "Ascent home" }) do
            html.render Views::Components::BrandMark.new
            html.span { "Ascent" }
          end
          html.a(href: root_path, class: "auth-back") { "Back to Ascent" }
        end
      else
        html.render Views::Components::Navigation.new
      end

      html.main(class: authentication_page ? "auth-main" : "main-content", id: "main-content") do
        html.render Views::Components::FlashMessages.new
        concat(yield)
      end
      html.footer(class: "site-footer") do
        html.div(class: "site-footer-inner") do
          html.span { "© #{Time.current.year} MICharisma Inc." }
          html.div(class: "flex items-center gap-4") do
            html.a(href: new_inquiry_path, class: "site-footer-link") { "Inquiries" }
            html.a(href: terms_of_service_path, class: "site-footer-link") { "Terms of Service" }
          end
        end
      end
      concat(tier_lists_builder_tray) unless authentication_page
      html.render Views::Components::LabBanner.new
    end
  end
end
