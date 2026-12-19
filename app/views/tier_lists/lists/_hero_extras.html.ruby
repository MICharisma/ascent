output_buffer << Phlex::HTML.render_in(self) do |html|
  html.render Views::Components::ActionBar.new(record: list)
end
