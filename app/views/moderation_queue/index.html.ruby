links = [ [ "Reported content", moderation_reports_path ] ]
links << [ "Escalations", moderation_escalations_path ] if can_resolve_escalations?

output_buffer << render(MixingBoard::ReviewQueue.new(
  @queue, links: links, queue_path: method(:moderation_queue_path),
  item_path: ->(item) { moderation_item_path(subject_type: item.class.name, id: item.id, **queue_context) },
  approve_path: ->(item) { moderation_review_path(subject_type: item.class.name, id: item.id, **queue_context) },
  bulk_path: moderation_bulk_path(**queue_context), bulk_reason: @bulk_reason
))
