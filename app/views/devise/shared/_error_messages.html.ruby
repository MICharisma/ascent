output_buffer << Phlex::HTML.render_in(self) do |html|
  if resource.errors.any?
    html.div(class: "auth-errors", id: "error_explanation", role: "alert", tabindex: "-1") do
      html.h2 { "Please check the following" }
      html.ul do
        resource.errors.full_messages.each do |message|
          html.li { message }
        end
      end
    end
  end
end
