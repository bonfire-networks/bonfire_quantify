defmodule Bonfire.Quantify.Currency do
  @moduledoc "Converts between `Money` values (from `ex_money`) and measures in the unit of a currency."

  alias Bonfire.Quantify.Measure
  alias Bonfire.Quantify.Measures
  alias Bonfire.Quantify.Units

  import Bonfire.Common.Config, only: [repo: 0]

  @doc "Makes a measure of the amount of the money, in the unit of its currency."
  def to_measure(creator, %Money{amount: amount, currency: currency}) do
    with {:ok, unit} <- Units.get_or_create_currency(currency, creator) do
      Measures.create(creator, unit, %{has_numerical_value: amount})
    end
  end

  @doc "Makes a `Money` of a measure that is in the unit of a currency, with the same amount. Fails with an error if the unit is not a currency."
  def to_money(%Measure{has_numerical_value: amount} = measure) do
    case repo().maybe_preload(measure, :unit) do
      %{unit: %{symbol: code} = unit} when is_binary(code) ->
        with true <- Units.currency?(unit),
             %Money{} = money <- Money.new(code, amount) do
          {:ok, money}
        else
          {:error, e} -> {:error, e}
          _ -> {:error, "The unit of the measure is not a currency"}
        end

      _ ->
        {:error, "The unit of the measure is not a currency"}
    end
  end
end
