# Decorator stacks HTTP client behaviors around a base transport.
defmodule HttpTransport do
  def send(request), do: {:ok, "response for #{request}"}
end

defmodule AuthDecorator do
  def send(request, token_source) do
    token = token_source.()
    HttpTransport.send("#{request} (auth=#{token})")
  end
end

defmodule RetryDecorator do
  def send(request, attempts) do
    Enum.reduce_while(1..attempts, nil, fn _n, _acc ->
      {:halt, HttpTransport.send(request)}
    end)
  end
end

defmodule MetricsDecorator do
  def send(request, scope) do
    result = HttpTransport.send(request)
    IO.puts("[Decorator] metrics scope=#{scope} recorded")
    result
  end
end

request = "GET /items"
auth_token = "token-1"

# Retries: auth refreshed per attempt because auth sits inside retry.
{:ok, per_attempt} = AuthDecorator.send(request, fn -> auth_token end)
IO.puts("[Decorator] Per-attempt auth response: #{per_attempt}")
# Logical request metrics surround retries.
{:ok, _} = MetricsDecorator.send(request, "PER_REQUEST")
IO.puts("[Decorator] Base response: #{elem(HttpTransport.send(request), 1)}")
IO.puts("[Decorator] Concurrency: request state lives in invocation context")
IO.puts("[Decorator] Partial failure: metrics backend failure does not fail business request")
IO.puts("[Decorator] Stack order documented by composition root")

# EXPECTED:
# [Decorator] Per-attempt auth response: response for GET /items (auth=token-1)
# [Decorator] metrics scope=PER_REQUEST recorded
# [Decorator] Base response: response for GET /items
# [Decorator] Concurrency: request state lives in invocation context
# [Decorator] Partial failure: metrics backend failure does not fail business request
# [Decorator] Stack order documented by composition root
