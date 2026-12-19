output_buffer << Phlex::HTML.render_in(self) do |html|
  concat(render layout: "devise/shared/card", locals: { title: "Connect to Rizz", description: "Check both sides before you connect." } do
    html.dl(class: "auth-form") do
      html.div(class: "auth-field") do
        html.dt { "Ascent account" }
        html.dd { [ @voter.handle, masked_email(@voter.email), @voter.name.presence ].compact_blank.join(" · ") }
      end
      html.div(class: "auth-field") do
        html.dt { "Requested by Rizz" }
        html.dd { @handoff.speaker_label }
      end
    end
    html.p(class: "auth-hint") do
      html.plain "Connecting lets "
      concat @handoff.speaker_label
      html.plain " sign you in to this Ascent account. You can still sign in here with your own password."
    end
    html.div(class: "auth-links") do
      concat button_to "Connect this account", rizz_claim_confirm_path, method: :post, class: "auth-submit", form: { data: { turbo: false } }
      concat button_to "Cancel", rizz_claim_cancel_path, method: :post, class: "auth-google"
    end
  end)
end
