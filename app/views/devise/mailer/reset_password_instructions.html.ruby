output_buffer << Phlex::HTML.render_in(self) do |html|
  html.p(style: "margin: 0 0 16px;") { "Someone, hopefully you, asked to reset the password on your Ascent account." }
  html.render html.partial("devise/mailer/button", url: edit_password_url(@resource, reset_password_token: @token), label: "Choose a new password")
  html.p(style: "margin: 0;") do
    html.plain "This link works for "
    concat pluralize(Devise.reset_password_within.in_hours.to_i, "hour")
    html.plain ". If you didn't ask, ignore this email and your password stays the same."
  end
end
