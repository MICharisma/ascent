# frozen_string_literal: true

class Views::Authentication::Access < Views::Authentication::Card
  extend Phlex::Rails::HelperMacros
  include Phlex::Rails::Helpers::FormFor

  register_value_helper :resource
  register_value_helper :resource_name
  register_value_helper :devise_mapping
  register_value_helper :controller_name

  def sign_in_options
    return unless Voter.google_sign_in_available? || RizzSignIn.enabled?

    div(class: "auth-form") do
      sign_in_with_google if Voter.google_sign_in_available?
      if RizzSignIn.enabled?
        button_to I18n.t("authentication.sign_in_with_rizz"), rizz_auth_path, method: :post,
          class: "auth-submit auth-rizz", form: { data: { turbo: false } }
      end
    end
    divider "or use your email"
  end

  def registration_options
    return unless Voter.google_sign_in_available?

    sign_in_with_google
    divider "or use your email"
  end

  def sign_in_form
    account_form voter_session_path do |form|
      email form, autofocus: true
      field form, :password, type: :password, autocomplete: "current-password", required: true
      sign_in_help form
      form.button "Log in", class: "auth-submit"
    end
  end

  def registration_form(minimum)
    errors_for resource
    account_form voter_registration_path do |form|
      name_fields form, autofocus: true
      email form
      new_password_fields form, minlength: minimum, hint: password_hint(minimum), confirmation: "Confirm password"
      form.button "Sign up", class: "auth-submit"
      p(class: "auth-hint") { "We'll email you a link to confirm your account." }
    end
  end

  def email_instructions(path, submit)
    errors_for resource
    account_form path, method: :post do |form|
      email form, autofocus: true
      form.button submit, class: "auth-submit"
    end
  end

  def password_reset(minimum)
    errors_for resource
    account_form voter_password_path, method: :put do |form|
      form.hidden_field :reset_password_token
      new_password_fields form, label: "New password", autofocus: true, minlength: minimum,
        hint: password_hint(minimum), confirmation: "Confirm new password"
      form.button "Change my password", class: "auth-submit"
    end
  end

  def help_links
    nav(class: "auth-links", "aria-label": "Account help") do
      if controller_name != "sessions"
        p do
          plain "Already have an account? "
          link_to "Log in", new_voter_session_path
        end
      end
      if devise_mapping.registerable? && controller_name != "registrations"
        p do
          plain "New to Ascent? "
          link_to "Sign up", new_voter_registration_path
        end
      end
      if devise_mapping.confirmable? && controller_name != "confirmations"
        link_to "Didn't receive confirmation instructions?", new_voter_confirmation_path, class: "auth-help-link"
      end
    end
  end

  private

  def sign_in_with_google
    google_font "500"
    google_button I18n.t("authentication.continue_with_google"), path: voter_google_oauth2_omniauth_authorize_path
  end

  def account_form(path, **options, &)
    form_for resource, as: resource_name, url: path, html: { class: "auth-form", **options }, &
  end

  def email(form, autofocus: false)
    field form, :email, type: :email, autofocus: autofocus, autocomplete: "email", required: true
  end

  def password_hint(minimum)
    "At least #{minimum} characters."
  end

  def sign_in_help(form)
    div(class: "auth-options") do
      if devise_mapping.rememberable?
        form.label :remember_me, class: "auth-remember" do
          form.check_box :remember_me
          span { "Remember me" }
        end
      end
      link_to "Forgot your password?", new_voter_password_path
    end
  end
end
