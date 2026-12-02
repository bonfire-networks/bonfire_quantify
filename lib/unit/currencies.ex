defmodule Bonfire.Quantify.Currencies do
  @moduledoc "A `Needle.Virtual` with one fixed pointer that means \"ISO 4217 currencies\". The unit of a currency has this pointer as its context, and its symbol is the currency's code."
  use Needle.Virtual,
    otp_app: :bonfire_quantify,
    table_id: "1S04217CVRRENC1ES0QVANT1T1",
    source: "bonfire_quantify_currencies"

  @id "1S04217CVRRENC1ES0F1XEDPT1"

  @doc "The id of the fixed pointer."
  def id, do: @id

  virtual_schema do
  end
end
