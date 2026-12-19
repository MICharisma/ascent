# frozen_string_literal: true

class Views::Authentication::Claim < Views::Authentication::Handoff
  def signed_in_notice(voter)
    p(class: "auth-hint", role: "status") do
      plain "This browser is signed in as "
      plain signed_in_label(voter)
      plain ". Confirm with Google or your password to continue."
    end
  end

  def confirm_with_google
    google_font "500;600"
    google_proof "Confirm with Google"
    divider "or confirm with your password"
  end

  def confirm_with_password(voter)
    form_with url: rizz_claim_verify_password_path, class: "auth-form" do |form|
      div(class: "auth-field") do
        form.label :email, "Email"
        form.email_field :email, value: voter&.email, autocomplete: "email", required: true, class: "auth-input"
      end
      div(class: "auth-field") do
        form.label :password, "Password"
        form.password_field :password, autocomplete: "current-password", required: true, class: "auth-input"
      end
      form.submit "Confirm with password", class: "auth-submit"
    end
  end

  def accounts(voter, handoff)
    dl(class: "auth-form") do
      div(class: "auth-field") do
        dt { "Ascent account" }
        dd { [ voter.handle, RizzSignIn.mask_email(voter.email), voter.name.presence ].compact_blank.join(" · ") }
      end
      div(class: "auth-field") do
        dt { "Requested by Rizz" }
        dd { handoff.speaker_label }
      end
    end
  end

  def connection_notice(handoff)
    p(class: "auth-hint") do
      plain "Connecting lets "
      plain handoff.speaker_label
      plain " sign you in to this Ascent account. You can still sign in here with your own password."
    end
  end

  def confirm_or_cancel
    div(class: "auth-links") do
      button_to "Connect this account", rizz_claim_confirm_path, method: :post, class: "auth-submit", form: { data: { turbo: false } }
      button_to "Cancel", rizz_claim_cancel_path, method: :post, class: "auth-google"
    end
  end
end
