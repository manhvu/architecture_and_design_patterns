# Context (Order) delegates the pay step to the chosen Strategy.
# Strategy = PayMethod behaviour. Concrete strategies = CardPay, CashPay.
defmodule CardPay do
  def pay(amount), do: "[Strategy] Paying $#{amount} by card (gateway approved)"
end

defmodule CashPay do
  def pay(amount), do: "[Strategy] Paying $#{amount} by cash (drawer opened)"
end

defmodule Order do
  # Context: owns flow, delegates variant step
  def checkout(amount, pay_fn) do
    IO.puts(pay_fn.(amount))
  end
end

Order.checkout(100, &CardPay.pay/1)
Order.checkout(100, &CashPay.pay/1)
