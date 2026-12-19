output_buffer << Phlex::HTML.render_in(self) do |html|
  html.p(style: "margin: 0 0 16px;") do
    html.strong { "From:" }
    html.plain(" #{@email}")
    html.plain(" (#{@voter.full_name}, Voter ##{@voter.id})") if @voter
  end
  html.p(style: "margin: 0 0 16px;") do
    html.strong { "Subject:" }
    html.plain(" #{@subject}")
  end
  html.hr(style: "border: 0; border-top: 1px solid #e5e0d8; margin: 20px 0;")
  html.div(style: "white-space: pre-wrap;") { @message }
end
