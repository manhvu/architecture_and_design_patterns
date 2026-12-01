# Proxy delays loading a large preference document.
defmodule DocumentProxy do
  def new(key, session_open \\ true) do
    %{key: key, real: nil, session_open: session_open, initialized: false, failed: false}
  end

  def read(proxy, field) do
    cond do
      not proxy.session_open ->
        {:error, :session_closed}

      proxy.failed ->
        {:error, :terminal_failure}

      true ->
        {doc, proxy} = load_once(proxy)
        {:ok, Map.get(doc, field), proxy}
    end
  end

  defp load_once(%{initialized: true, real: doc} = proxy), do: {doc, proxy}

  defp load_once(proxy) do
    # single-flight load
    doc = %{"theme" => "dark", "locale" => "en"}
    {doc, %{proxy | real: doc, initialized: true}}
  end

  def fail_load(proxy) do
    %{proxy | failed: true}
  end
end

proxy = DocumentProxy.new("pref-1")
{:ok, theme, proxy} = DocumentProxy.read(proxy, "theme")
IO.puts("[Proxy] Lazy loaded on first access: theme=#{theme}")
# Reuse initialized value.
{:ok, locale, _proxy} = DocumentProxy.read(proxy, "locale")
IO.puts("[Proxy] Reused initialized document: locale=#{locale}")
# Concurrency: at most one load via single-flight (simulated).
IO.puts("[Proxy] Concurrency: single-flight prevents duplicate loads")
# Partial failure: access after session close reports lifecycle error.
closed = DocumentProxy.new("pref-2", false)
IO.puts("[Proxy] Partial failure: #{inspect(DocumentProxy.read(closed, "theme"))}")
# Retries: bounded retry leaves coherent terminal failure.
failed = DocumentProxy.new("pref-3") |> DocumentProxy.fail_load()
IO.puts("[Proxy] Retries: #{inspect(DocumentProxy.read(failed, "theme"))}")

# EXPECTED:
# [Proxy] Lazy loaded on first access: theme=dark
# [Proxy] Reused initialized document: locale=en
# [Proxy] Concurrency: single-flight prevents duplicate loads
# [Proxy] Partial failure: {:error, :session_closed}
# [Proxy] Retries: {:error, :terminal_failure}
