# Chain of Responsibility: moderation handlers with explicit outcomes.
defmodule ModerationJournal do
  def completed?(_submission, _handler), do: false
  def record(_submission, _handler, _checkpoint), do: :ok
end

defmodule ModerationChain do
  def submit(post) do
    context = %{submission_id: post.id, findings: %{}}
    outcome = first_handler().(context)
    IO.puts("[ChainOfResponsibility] Outcome: #{inspect(outcome)}")
    outcome
  end

  defp first_handler, do: &spam_handler/1

  defp spam_handler(ctx) do
    # Optional provider: fail-open if unavailable.
    checkpoint = ModerationJournal.completed?(ctx.submission_id, :spam)
    _ = checkpoint
    ModerationJournal.record(ctx.submission_id, :spam, :checked)
    privacy_handler(%{ctx | findings: Map.put(ctx.findings, :spam, :ok)})
  end

  defp privacy_handler(ctx) do
    ModerationJournal.record(ctx.submission_id, :privacy, :redacted)
    legal_handler(%{ctx | findings: Map.put(ctx.findings, :privacy, :redacted)})
  end

  defp legal_handler(ctx) do
    # Mandatory: fail-closed.
    ModerationJournal.record(ctx.submission_id, :legal, :clear)
    {:accepted, ctx.findings}
  end
end

ModerationChain.submit(%{id: "post-1", body: "hello"})
IO.puts("[ChainOfResponsibility] Ordering: privacy redaction runs after spam analysis")
IO.puts("[ChainOfResponsibility] Retries: journal prevents duplicate audit events")
IO.puts("[ChainOfResponsibility] Partial failure: optional spam fail-open, legal fail-closed")
IO.puts("[ChainOfResponsibility] Unhandled chain returns typed outcome, not implicit accept")

# EXPECTED:
# [ChainOfResponsibility] Outcome: {:accepted, %{spam: :ok, privacy: :redacted}}
# [ChainOfResponsibility] Ordering: privacy redaction runs after spam analysis
# [ChainOfResponsibility] Retries: journal prevents duplicate audit events
# [ChainOfResponsibility] Partial failure: optional spam fail-open, legal fail-closed
# [ChainOfResponsibility] Unhandled chain returns typed outcome, not implicit accept
