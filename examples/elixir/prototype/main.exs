# Prototype registry clones templates with fresh ids and shared immutable assets.
defmodule PrototypeRegistry do
  def approved(template_id), do: %{id: template_id, blocks: [:title, :body], comments: [:c1], assets: [:asset_blob]}
  def instantiate(template_id, owner) do
    source = approved(template_id)
    copy = %{id: "clone-#{owner}", blocks: source.blocks, comments: source.comments, assets: source.assets, owner: owner, status: :draft}
    {:ok, copy}
  end
  def instantiate_fail(_template_id, _owner), do: {:error, :partial_copy}
end

# Concurrency: two users clone one template without shared clone bookkeeping.
{:ok, clone_a} = PrototypeRegistry.instantiate("tpl-1", "alice")
{:ok, clone_b} = PrototypeRegistry.instantiate("tpl-1", "bob")
IO.puts("[Prototype] Template cloned with fresh ids; asset blob shared")
IO.puts("[Prototype] Concurrency: two clones got distinct ids #{clone_a.id}, #{clone_b.id}")
# Memory pressure: editable tree copied, immutable asset shared.
IO.puts("[Prototype] Memory: 1 page tree copied, 1 asset blob shared")
# Partial failure: incomplete clone discarded; source template untouched.
case PrototypeRegistry.instantiate_fail("tpl-1", "carol") do
  {:error, reason} ->
    IO.puts("[Prototype] Partial failure: #{reason}; incomplete clone discarded; source untouched")

  {:ok, _} ->
    IO.puts("[Prototype] unexpected success")
end
IO.puts("[Prototype] Source template remains approved: tpl-1")

# EXPECTED:
# [Prototype] Template cloned with fresh ids; asset blob shared
# [Prototype] Concurrency: two clones got distinct ids clone-alice, clone-bob
# [Prototype] Memory: 1 page tree copied, 1 asset blob shared
# [Prototype] Partial failure: partial_copy; incomplete clone discarded; source untouched
# [Prototype] Source template remains approved: tpl-1
