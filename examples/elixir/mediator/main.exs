# Mediator coordinates fulfillment components without direct colleague calls.
defmodule FulfillmentMediator do
  def on(event, state) do
    if MapSet.member?(state.handled, event.id) do
      {:duplicate, state}
    else
      order = Map.get(state.orders, event.order_id, %{version: 0, status: :new})
      if order.version != event.expected_version do
        {:stale, state}
      else
        transition = decide(order, event)
        state = %{state | orders: Map.put(state.orders, event.order_id, %{order | version: order.version + 1, status: transition.status}), handled: MapSet.put(state.handled, event.id)}
        {:ok, transition.actions, state}
      end
    end
  end

  defp decide(_order, %{type: :reserved}) do
    %{status: :payment_pending, actions: [:capture_payment]}
  end

  defp decide(order, %{type: :paid}) do
    if Map.get(order, :shipment_failed, false) do
      %{status: :compensation_needed, actions: [:compensate_payment]}
    else
      %{status: :shipped, actions: [:create_shipment, :notify_customer]}
    end
  end
end

state = %{handled: MapSet.new(), orders: %{}}
event1 = %{id: "evt-1", order_id: "ord-1", type: :reserved, expected_version: 0}
{:ok, actions1, state} = FulfillmentMediator.on(event1, state)
IO.puts("[Mediator] Reserved -> #{inspect(actions1)}")
# Retries: redelivered event deduplicated.
{:duplicate, _} = FulfillmentMediator.on(event1, state)
IO.puts("[Mediator] Retries: duplicate event deduplicated")
# Partial failure: payment succeeded, shipment failed -> compensation.
event2 = %{id: "evt-2", order_id: "ord-1", type: :paid, expected_version: 1}
state = %{state | orders: Map.put(state.orders, "ord-1", Map.put(state.orders["ord-1"], :shipment_failed, true))}
{:ok, actions2, _state} = FulfillmentMediator.on(event2, state)
IO.puts("[Mediator] Partial failure: #{inspect(actions2)}")
# Concurrency: stale version rejected.
event3 = %{id: "evt-3", order_id: "ord-1", type: :paid, expected_version: 0}
{:stale, _} = FulfillmentMediator.on(event3, state)
IO.puts("[Mediator] Concurrency: stale event version rejected")

# EXPECTED:
# [Mediator] Reserved -> [:capture_payment]
# [Mediator] Retries: duplicate event deduplicated
# [Mediator] Partial failure: [:compensate_payment]
# [Mediator] Concurrency: stale event version rejected
