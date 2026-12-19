# frozen_string_literal: true

class Views::Authentication::RizzSignup < Views::Authentication::Handoff
  def initialize(handoff, voter)
    super(copy(:title), copy(:description))
    @handoff = handoff
    @voter = voter
  end

  def signed_in_notice(voter)
    p(class: "auth-hint", role: "status") { copy(:signed_in_notice, account: signed_in_label(voter)) }
  end

  def google_link
    google_font "500;600"
    div(class: "auth-google-callout") do
      if @handoff.google_uid.present?
        p(class: "auth-hint", role: "status") { copy(:google_linked) }
      else
        p(class: "auth-google-callout-title") { copy(:google_summary) }
        p(class: "auth-hint") { copy(:google_hint, email: RizzSignIn.mask_email(@handoff.email)) }
        google_proof copy(:google_button)
      end
    end
  end

  def signup_form(minimum, handle_taken:)
    errors_for @voter
    form_with model: @voter, scope: :voter, url: rizz_create_path, class: "auth-form", data: { turbo: false } do |form|
      field form, :email, type: :email, value: @handoff.email, readonly: true, hint: copy(:email_hint)
      name_fields form, first: copy(:first_name), last: copy(:last_name)
      handle_field form, taken: handle_taken
      field form, :display_name, label: copy(:display_name), autocomplete: "nickname", required: true, maxlength: 60
      optional_password form, minimum
      form.submit copy(:submit), class: "auth-submit"
    end
  end

  private

  def handle_field(form, taken:)
    field form, :username, label: copy(:handle), autocomplete: "username", required: true, minlength: 3, maxlength: 24,
      pattern: "[A-Za-z0-9_]{3,24}", hint: copy(:handle_hint)
    p(class: "auth-hint", role: "status") { copy(:handle_taken, handle: @voter.username) } if taken
  end

  def optional_password(form, minimum)
    details(class: "auth-field", open: @voter.errors[:password].any? || @voter.errors[:password_confirmation].any?) do
      summary { copy(:password_summary) }
      new_password_fields form, hint: copy(:password_hint, minimum: minimum), confirmation: copy(:password_confirmation), required: false
    end
  end

  def copy(key, **options)
    I18n.t(key, scope: "rizz_auth.creations.new", **options)
  end
end
