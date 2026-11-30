# Subject = Photo contract (display/1). RealSubject = RealImage (costly load).
# Proxy controls RealImage: loads once on first display, caches afterwards.
defmodule RealImage do
  # RealSubject: the expensive file load plus display.
  def load(name) do
    IO.puts("[Proxy] Loading #{name} from disk...")
    %{name: name}
  end

  def display(%{name: name}) do
    IO.puts("[Proxy] Displaying #{name}")
  end
end

defmodule ImageProxy do
  # Proxy: same display step, with a cached copy of the RealSubject.
  def new(name), do: %{name: name, real: nil}

  def display(%{real: nil, name: name} = proxy) do
    real = RealImage.load(name)
    RealImage.display(real)
    %{proxy | real: real}
  end

  def display(%{real: _cached, name: name} = proxy) do
    IO.puts("[Proxy] Displaying #{name} (from cache)")
    proxy
  end
end

# Client (Gallery) displays through the Proxy contract twice.
proxy = ImageProxy.new("photo.png")
proxy = ImageProxy.display(proxy)
ImageProxy.display(proxy)
