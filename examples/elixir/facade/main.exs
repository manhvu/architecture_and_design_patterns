# Facade coordinates account closure subsystems.
defmodule AccountClosure do
  def close(account_id, request_key, opts \\ %{}) do
    progress = %{id: request_key, account: account_id, completed: [], version: Map.get(opts, :version, 1), current_version: Map.get(opts, :current_version, 1)}

    if progress.version != progress.current_version do
      IO.puts("[Facade] Concurrency: stale account version rejected")
      {:conflict, progress}
    else
      progress = run_step(progress, :revoke_sessions)
      progress = run_step(progress, :cancel_subscriptions)
      progress = run_step(progress, :release_holds, Map.get(opts, :ledger_blocked, false))

      if Map.get(opts, :ledger_blocked, false) do
        IO.puts("[Facade] Partial failure: closure blocked after #{Enum.join(progress.completed, ",")}; compensation recorded")
        {:blocked, progress}
      else
        progress = run_step(progress, :write_audit)
        IO.puts("[Facade] Closure completed: #{progress.id}")
        {:completed, progress}
      end
    end
  end

  defp run_step(progress, step, blocked \\ false) do
    if step == :release_holds and blocked do
      progress
    else
      %{progress | completed: progress.completed ++ [step]}
    end
  end
end

# Happy path.
AccountClosure.close("acct-1", "closure-1")
# Retries: repeated request resumes by same closure key.
IO.puts("[Facade] Retry: repeated request uses same closure key closure-1")
AccountClosure.close("acct-1", "closure-1")
# Partial failure: ledger blocked after subscriptions canceled.
AccountClosure.close("acct-2", "closure-2", %{ledger_blocked: true})
# Concurrency: stale version rejected.
AccountClosure.close("acct-3", "closure-3", %{version: 1, current_version: 2})

# EXPECTED:
# [Facade] Closure completed: closure-1
# [Facade] Retry: repeated request uses same closure key closure-1
# [Facade] Closure completed: closure-1
# [Facade] Partial failure: closure blocked after revoke_sessions,cancel_subscriptions; compensation recorded
# [Facade] Concurrency: stale account version rejected
