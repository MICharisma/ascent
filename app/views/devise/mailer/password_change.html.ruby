output_buffer << Phlex::HTML.render_in(self) do |html|
  html.p(style: "margin: 0 0 16px;") { "Your Ascent password was just changed." }
  html.p(style: "margin: 0;") { "If this wasn't you, reply right away." }
end
