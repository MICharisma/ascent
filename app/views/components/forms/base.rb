# frozen_string_literal: true

# Every resource form: the error summary, one labelled row per field, and the submit button.
#   class Views::Issues::IssueForm < Views::Components::Forms::Base
#     def view_template
#       row field(:title).text
#       row field(:topic_id).collection_select(::Topic.order(:title), text: :title, prompt: "Select a topic")
#     end
#   end
class Views::Components::Forms::Base < Views::Components::Base
  include Views::Components

  attr_reader :model

  def initialize(model, **attributes)
    @model = model
    @attributes = attributes
  end

  def around_template
    form_with(model:, html: @attributes) do |form|
      @form = form
      FormErrors(record: model)
      yield
      div { form.submit submit_value, class: "primary" }
    end
  end

  def field(key)
    Views::Components::Forms::Field.new(@form, key)
  end

  def row(control, label: nil)
    div { control.call(label) }
  end

  private

  def jurisdiction_choices
    ::Jurisdiction.includes(:jurisdictionable).map { [ jurisdiction_label(it), it.id ] }.sort
  end

  def jurisdiction_label(jurisdiction)
    "#{jurisdiction.name} (#{jurisdiction.jurisdictionable_type.titleize})"
  end

  def submit_value
    "#{@model.persisted? ? "Update" : "Create"} #{@model.model_name.human}"
  end
end
