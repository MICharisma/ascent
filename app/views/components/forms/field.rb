# frozen_string_literal: true

# Keep the Superform field syntax in resource forms and the scaffold generator.
# Defer the builder calls so row can put the label and control inside the same div.
class Views::Components::Forms::Field < Data.define(:form, :key)
  def text(**) = control { form.text_field key, **attributes, ** }
  def textarea(**) = control { form.text_area key, **attributes, ** }
  def number(**) = control { form.number_field key, **attributes, ** }
  def checkbox(**) = control { form.checkbox key, **attributes, ** }
  def date(**) = control { form.date_field key, **attributes, ** }
  def datetime(**) = control { form.datetime_local_field key, include_seconds: false, **attributes, ** }
  def password(**) = control { form.password_field key, **attributes, ** }
  def file(**) = control { form.file_field key, **attributes, ** }
  def input(type:, **) = text(type:, **)

  def collection_select(records, text:, prompt: nil, include_blank: nil, **)
    control { form.collection_select key, records, :id, text, selection(prompt, include_blank), attributes.merge(**) }
  end

  def select_choices(pairs, prompt: nil, include_blank: nil, **)
    control { form.select key, pairs, selection(prompt, include_blank), attributes.merge(**) }
  end

  private

  def selection(prompt, include_blank)
    { prompt:, include_blank:, selected: form.object.public_send(key) || "" }
  end

  def control(&input)
    ->(label) do
      form.label key, label
      input.call
    end
  end

  # A missing topic reports its error on :topic while the form edits :topic_id.
  def attributes
    errors = form.object.errors
    return {} unless errors.include?(key) || errors.include?(key.to_s.delete_suffix("_id").to_sym)

    { class: "error" }
  end
end
