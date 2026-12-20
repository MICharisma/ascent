# frozen_string_literal: true

class Views::Components::ResultsFrame < Views::ApplicationView
  prop :frame, String
  prop :count, _Nilable(Integer)
  prop :title, _Nilable(String)

  prop :heading, _Callable?
  prop :aside, _Callable?

  def view_template
    updating = view_context.turbo_frame_request_id == @frame
    unless updating
      @heading&.call
      @aside&.call
    end
    turbo_frame_tag @frame, target: "_top", class: "index-results", data: {
      controller: "paged-list", turbo_action: "advance", analytics_result_count: @count,
      title: ("#{@title} · #{PageMetaHelper::SITE_NAME}" if @title),
      action: "click->paged-list#route:capture submit->paged-list#route:capture turbo:before-frame-render->paged-list#prepare:self turbo:frame-load->paged-list#settle:self"
    } do
      template(data: { index_header: true }) { @heading.call } if @heading && updating
      yield
    end
  end
end
