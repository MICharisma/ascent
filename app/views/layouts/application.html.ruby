authentication = content_for?(:authentication_page)
output_buffer << Views::Layouts::Application.new(authentication:, level: controller_name).render_in(self) do |site|
  site.head do
    site.metadata analytics_context
    concat yield :head
    site.assets
    site.umami_tracker
  end

  site.shell do
    site.navigation
    site.content { concat yield }
    site.footer_links
    site.tier_lists_builder_tray unless authentication
    site.render Views::Components::LabBanner.new
  end
end
