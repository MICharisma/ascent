# frozen_string_literal: true

class Views::Authentication::Handoff < Views::Authentication::Card
  def cancel(path, label: "Cancel")
    div(class: "auth-links") { button_to label, path, method: :post, class: "auth-cancel" }
  end

  private

  def signed_in_label(voter)
    voter.handle || RizzSignIn.mask_email(voter.email)
  end

  def google_proof(label)
    google_button label, path: "/auth/rizz/claim/google", prominent: true
  end
end
