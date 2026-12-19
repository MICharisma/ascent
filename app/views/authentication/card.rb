# frozen_string_literal: true

class Views::Authentication::Card < Views::ApplicationView
  include Phlex::Rails::Helpers::ImageTag

  def initialize(title, description)
    @title = title
    @description = description
  end

  def view_template
    page_meta title: @title, noindex: true
    view_context.content_for :authentication_page, "true"
    div(class: "auth-shell") do
      story
      section(class: "auth-card", "aria-labelledby": "auth-title") do
        heading
        yield
      end
    end
    credit
  end

  private

  def story
    aside(class: "auth-story", "aria-label": "About Ascent") do
      link_to "MICharisma", "https://micharisma.com", class: "auth-family"
      div(class: "auth-story-copy") do
        p(class: "auth-eyebrow") { "A little more say." }
        h2 do
          plain "More than"
          br
          plain "one vote."
        end
        p { "Explore candidates, compare ideas, and build your ballot." }
      end
      div(class: "auth-landscape", "aria-hidden": "true") { BrandMark() }
      p(class: "auth-story-footer") { "Ascent · A MICharisma app" }
    end
  end

  def heading
    header(class: "auth-heading") do
      p(class: "auth-eyebrow") { "Your Ascent account" }
      h1(id: "auth-title") { @title }
      p { @description }
    end
  end

  def credit
    p(class: "auth-credit") do
      plain "Made by "
      link_to "MICharisma", "https://micharisma.com"
    end
  end

  def errors_for(resource)
    return if resource.errors.empty?

    div(class: "auth-errors", id: "error_explanation", role: "alert", tabindex: "-1") do
      h2 { "Please check the following" }
      ul do
        resource.errors.full_messages.each do |message|
          li { message }
        end
      end
    end
  end

  def field(form, attribute, type: :text, label: nil, hint: nil, **options)
    errors = form.object.errors[attribute]
    id = "#{form.object_name}_#{attribute}"
    descriptions = []
    descriptions << "#{id}_hint" if hint
    descriptions << "#{id}_error" if errors.any?

    div(class: "auth-field") do
      form.label attribute, label
      form.public_send("#{type}_field", attribute, **options, class: "auth-input",
        aria: { invalid: errors.any?, describedby: descriptions.presence&.join(" ") })
      p(id: "#{id}_hint", class: "auth-hint") { hint } if hint
      p(id: "#{id}_error", class: "auth-field-error") { errors.to_sentence } if errors.any?
    end
  end

  def name_fields(form, first: nil, last: nil, autofocus: false)
    div(class: "auth-name-fields") do
      field form, :first_name, label: first, autocomplete: "given-name", autofocus: autofocus, required: true
      field form, :last_name, label: last, autocomplete: "family-name", required: true
    end
  end

  def new_password_fields(form, hint:, confirmation:, label: nil, required: true, **options)
    field form, :password, type: :password, label: label, autocomplete: "new-password", required: required, hint: hint, **options
    field form, :password_confirmation, type: :password, label: confirmation, autocomplete: "new-password", required: required
  end

  def google_font(weights)
    view_context.content_for :head, view_context.tag.link(
      rel: "stylesheet", href: "https://fonts.googleapis.com/css2?family=Google+Sans:wght@#{weights}&display=swap"
    )
  end

  def google_button(label, path:, prominent: false)
    size = prominent ? 22 : 20
    classes = prominent ? "auth-google google-sign-in auth-google--prominent" : "auth-google google-sign-in"
    button_to path, method: :post, class: classes, form: { data: { turbo: false } } do
      image_tag "google-g.png", width: size, height: size, alt: "", aria: { hidden: true }
      span { label }
    end
  end

  def divider(text)
    div(class: "auth-divider") { span { text } }
  end
end
