output_buffer << Phlex::HTML.render_in(self) do |html|
  html.p(style: "margin: 28px 0;") do
    html.a(href: url.to_s, style: "display: inline-block; background: #1d1530; color: #fff2de; padding: 14px 28px; border-radius: 8px; font-weight: bold; text-decoration: none;") { label }
  end
  html.p(style: "margin: 0 0 20px; color: #695f72; font-size: 13px; word-break: break-all;") do
    html.plain "Button not working? Paste this link into your browser:"
    html.br
    html.a(href: url.to_s, style: "color: #1d1530;") { url }
  end
end
