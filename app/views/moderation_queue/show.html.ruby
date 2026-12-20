context_links = if @item.is_a?(TierLists::ListedItem) && @item.list.present?
  [ [ "View in Slate ↗", tier_lists.list_path(@item.list) ] ]
elsif @item.is_a?(TierLists::List)
  [ [ "View Slate ↗", tier_lists.list_path(@item) ] ]
else
  []
end

neighbors = @review_navigation.paths do |item, **page|
  moderation_item_path(subject_type: item.class.name, id: item.id, **queue_context.merge(page))
end
item_params = { subject_type: @item.class.name, id: @item.id, **queue_context }

output_buffer << render(MixingBoard::ReviewDetail.new(
  @item, decisions: @decisions, escalation: @escalation, can_decide: @can_decide,
  queue_path: moderation_queue_path(**queue_context), decision_path: moderation_review_path(**item_params),
  escalate_path: moderation_escalate_path(**item_params), context_links: context_links,
  position_label: @review_navigation.position_label, **neighbors
))
