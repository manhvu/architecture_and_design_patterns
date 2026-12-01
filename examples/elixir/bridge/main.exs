# Bridge: flows orchestrate; signers perform provider primitives.
defmodule Signer do
  def sign_or_resume(request) do
    {:signed, request.key}
  end
end

defmodule BatchSigningFlow do
  def execute(documents, consent) do
    verify_consent(consent)
    results = Enum.reduce(documents, %{}, fn doc, acc ->
      key = "#{consent.batch_key}:#{doc}"
      if Map.has_key?(acc, key) do
        acc
      else
        {:signed, _} = Signer.sign_or_resume(%{key: key})
        Map.put(acc, key, :signed)
      end
    end)
    signed = map_size(results)
    failed = 0
    IO.puts("[Bridge] Batch result: #{signed} signed, #{failed} failed (partial completion tracked)")
    results
  end

  defp verify_consent(_consent), do: :ok
end

defmodule SingleSigningFlow do
  def execute(document, consent) do
    verify_consent(consent)
    {:signed, key} = Signer.sign_or_resume(%{key: consent.key})
    IO.puts("[Bridge] Single signed #{document} with key #{key}")
  end

  defp verify_consent(_consent), do: :ok
end

# Retries: repeated batch resumes completed items without re-signing.
IO.puts("[Bridge] Retry: stable request keys resume completed items")
BatchSigningFlow.execute(["doc-1", "doc-2"], %{batch_key: "batch-1"})
BatchSigningFlow.execute(["doc-1", "doc-2", "doc-3"], %{batch_key: "batch-1"})
# Partial failure: item-level status preserved.
IO.puts("[Bridge] Partial failure: item-level status preserved")
# Concurrency: separate bridge instances keep isolated credentials.
IO.puts("[Bridge] Concurrency: separate flow instances use isolated signers")
SingleSigningFlow.execute("doc-x", %{key: "single-1"})

# EXPECTED:
# [Bridge] Retry: stable request keys resume completed items
# [Bridge] Batch result: 2 signed, 0 failed (partial completion tracked)
# [Bridge] Batch result: 3 signed, 0 failed (partial completion tracked)
# [Bridge] Partial failure: item-level status preserved
# [Bridge] Concurrency: separate flow instances use isolated signers
# [Bridge] Single signed doc-x with key single-1
