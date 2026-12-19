output_buffer << Phlex::HTML.render_in(self) do |html|
  header_links = [ [ "Reported content", moderation_reports_path ] ]
  header_links << [ "Escalations", moderation_escalations_path ] if can_resolve_escalations?
  html.render html.partial(
    "mixing_board/moderation/queue",
    items: @items,
    counts: @counts,
    selected_type: @selected_type,
    status: @queue.status,
    total: @queue.total,
    page: @queue.page,
    pages: @queue.pages,
    offset: @queue.offset,
    title: "Moderation queue",
    header_links: header_links,
    queue_path: ->(type) { moderation_queue_path(**({ item_type: type }.compact)) },
    page_path: ->(p) { moderation_queue_path(**({ item_type: @selected_type, page: (p > 1 ? p : nil) }.compact)) },
    item_path_proc: ->(item) { moderation_item_path(subject_type: item.class.name, id: item.id, **queue_context) },
    approve_path_proc: ->(item) { moderation_review_path(subject_type: item.class.name, id: item.id, **queue_context) },
    bulk_path: moderation_bulk_path(**queue_context),
    bulk_reason: @bulk_reason,
    show_shortcuts: true
  )
end
