output_buffer << Phlex::HTML.render_in(self) do |html|
  if RizzSignIn.enabled?
    html.raw button_to t("authentication.sign_in_with_rizz"), rizz_auth_path, method: :post, class: "auth-submit auth-rizz", form: { data: { turbo: false } }
  end
end
