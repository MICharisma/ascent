# frozen_string_literal: true

class Views::Layouts::Application < Views::ApplicationView
  extend Phlex::Rails::HelperMacros
  register_output_helper :page_meta_tags
  register_output_helper :csrf_meta_tags
  register_output_helper :csp_meta_tag
  register_output_helper :load_google_fonts
  register_output_helper :stylesheet_link_tag
  register_output_helper :javascript_importmap_tags
  register_output_helper :umami_tracker
  register_output_helper :tier_lists_builder_tray

  def initialize(authentication:, level:)
    @authentication = authentication
    @level = level
  end

  def view_template
    doctype
    html(lang: "en") { yield }
  end

  def metadata(analytics)
    page_meta_tags
    meta(name: "viewport", content: "width=device-width,initial-scale=1")
    meta(name: "apple-mobile-web-app-capable", content: "yes")
    meta(name: "mobile-web-app-capable", content: "yes")
    csrf_meta_tags
    csp_meta_tag
    meta(name: "view-transition", content: "same-origin")
    meta(name: "turbo-cache-control", content: "no-cache") if %w[residence_claims past_residences].include?(view_context.controller_path)
    meta(name: "ascent-analytics", content: analytics.to_json)
  end

  def assets
    link(rel: "icon", href: "/icon.png", type: "image/png")
    link(rel: "icon", href: "/icon.svg", type: "image/svg+xml")
    link(rel: "apple-touch-icon", href: "/icon.png")
    load_google_fonts
    tailwind_stylesheet
    stylesheet_link_tag("shout_outs/feed", "shout_outs/effects", "shout_out_styles", "mixing_board_theme", "engagements", "data-turbo-track": "reload")
    javascript_importmap_tags
  end

  def shell
    body(class: ("auth-page" if @authentication), data: {
      controller: "butterfly motion",
      action: "turbo:frame-render->motion#reveal invalid->motion#point:capture turbo:before-stream-render@document->motion#feedback turbo:frame-missing->motion#redirect",
      butterfly_level_value: @level,
      butterfly_enabled_value: (!@authentication).to_s,
      butterfly_log_level_value: "debug"
    }) do
      a(href: "#main-content", class: "skip-link") { "Skip to main content" }
      yield
    end
  end

  def navigation
    return account_header if @authentication

    template(data: { butterfly_target: "template" }) { Butterfly() }
    Navigation()
  end

  def content
    main(class: @authentication ? "auth-main" : "main-content", id: "main-content", tabindex: -1) do
      FlashMessages()
      yield
    end
  end

  def footer_links
    footer(class: "site-footer") do
      div(class: "site-footer-inner") do
        span { "© #{Time.current.year} MICharisma Inc." }
        div(class: "flex items-center gap-4") do
          a(href: new_inquiry_path, class: "site-footer-link") { "Inquiries" }
          a(href: terms_of_service_path, class: "site-footer-link") { "Terms of Service" }
        end
      end
    end
  end

  private

  def tailwind_stylesheet
    if Rails.env.development?
      tailwind_build = Rails.root.join("app/assets/builds/tailwind.css")
      version = tailwind_build.exist? ? tailwind_build.mtime.to_i : Time.now.to_i
      link(rel: "stylesheet", href: "/dev-assets/tailwind.css?v=#{version}", data: { turbo_track: "reload" })
    else
      stylesheet_link_tag("tailwind", "data-turbo-track": "reload")
    end
  end

  def account_header
    header(class: "auth-header") do
      a(href: root_path, class: "auth-product", aria: { label: "Ascent home" }) do
        BrandMark()
        span { "Ascent" }
      end
      a(href: root_path, class: "auth-back") { "Back to Ascent" }
    end
  end
end
