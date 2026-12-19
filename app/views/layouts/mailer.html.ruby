output_buffer << Phlex::HTML.render_in(self) do |html|
  html.doctype
  html.html(lang: "en") do
    html.head do
      html.meta(charset: "utf-8")
      html.meta(name: "viewport", content: "width=device-width, initial-scale=1")
    end

    html.body(style: "margin: 0; padding: 0; background: #f6f3ee;") do
      html.table(role: "presentation", width: "100%", cellpadding: "0", cellspacing: "0", style: "background: #f6f3ee;") do
        html.tr do
          html.td(align: "center", style: "padding: 32px 16px;") do
            html.table(role: "presentation", width: "100%", cellpadding: "0", cellspacing: "0",
              style: "max-width: 520px; background: #ffffff; border-radius: 12px;") do
              html.tr do
                html.td(style: "background: #1d1530; color: #fff2de; padding: 20px 32px; border-radius: 12px 12px 0 0; font: bold 20px/1.2 -apple-system, 'Segoe UI', Helvetica, Arial, sans-serif; letter-spacing: 0.02em;") { "Ascent" }
              end
              html.tr do
                html.td(style: "padding: 32px; color: #1d1530; font: 16px/1.6 -apple-system, 'Segoe UI', Helvetica, Arial, sans-serif;") do
                  concat(yield)
                end
              end
            end
            html.p(style: "margin: 20px 0 0; color: #695f72; font: 13px/1.5 -apple-system, 'Segoe UI', Helvetica, Arial, sans-serif;") do
              "Ascent · A MICharisma app"
            end
          end
        end
      end
    end
  end
end
