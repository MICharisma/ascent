output_buffer << Phlex::HTML.render_in(self) do |html|
  context_links = if @item.is_a?(TierLists::ListedItem) && @item.list.present?
    [ [ "View in Slate ↗", tier_lists.list_path(@item.list) ] ]
  elsif @item.is_a?(TierLists::List)
    [ [ "View Slate ↗", tier_lists.list_path(@item) ] ]
  else
    []
  end
  prev_context = (@position == 0 && @queue.page > 1) ? queue_context.merge(page: @queue.page - 1) : queue_context
  next_context = (@position == MixingBoard::Queue::DEFAULT_PER_PAGE - 1 && @queue.page < @queue.pages) ? queue_context.merge(page: @queue.page + 1) : queue_context
  position_label = (@position ? "#{@queue.offset + @position + 1} of #{@queue.total} · #{@queue.type || "All submissions"} · #{@queue.status}" : nil)
  html.render html.partial(
    "mixing_board/moderation/detail",
    item: @item,
    position_label: position_label,
    queue_path: moderation_queue_path(**queue_context),
    decision_path: moderation_review_path(subject_type: @item.class.name, id: @item.id, **queue_context),
    escalate_path: moderation_escalate_path(subject_type: @item.class.name, id: @item.id, **queue_context),
    escalation: @escalation,
    context_links: context_links,
    previous_path: @previous_item ? moderation_item_path(subject_type: @previous_item.class.name, id: @previous_item.id, **prev_context) : nil,
    next_path: @next_item ? moderation_item_path(subject_type: @next_item.class.name, id: @next_item.id, **next_context) : nil,
    decisions: @decisions,
    can_decide: @can_decide,
    can_approve: @can_decide && MixingBoard.configuration.subject_for(@item.class)&.pending_values&.include?(mixing_board_status_for(@item))
  )
end
