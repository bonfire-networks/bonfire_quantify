# SPDX-License-Identifier: AGPL-3.0-only
defmodule Bonfire.Quantify.Measure do
  use Needle.Pointable,
    otp_app: :bonfire_quantify,
    source: "measurement_measure",
    table_id: "4EASVRES0RQVANT1T1ES0FVN1T"

  import Bonfire.Common.Repo.Utils, only: [change_public: 1, change_disabled: 1]
  use Bonfire.Common.E

  alias Ecto.Changeset
  @user Application.compile_env!(:bonfire, :user_schema)
  alias Bonfire.Common.Utils
  alias Bonfire.Quantify.Unit

  # @type t :: %__MODULE__{}

  pointable_schema do
    # an exact decimal; floats and integers given by callers are cast to it
    field(:has_numerical_value, :decimal)

    field(:is_public, :boolean, virtual: true)
    field(:published_at, :utc_datetime_usec)
    field(:is_disabled, :boolean, virtual: true, default: false)
    field(:disabled_at, :utc_datetime_usec)
    field(:deleted_at, :utc_datetime_usec)

    belongs_to(:unit, Unit)
    belongs_to(:creator, @user)

    timestamps(inserted_at: false)
  end

  @required ~w(has_numerical_value)a
  @cast @required ++ ~w(unit_id)a

  @doc "Casts an amount (a decimal, integer, float or numeric string) to a decimal. A float becomes the decimal of its shortest printed form, so `0.1` is exactly 0.1."
  def to_decimal(%Decimal{} = amount), do: amount
  def to_decimal(amount) when is_integer(amount), do: Decimal.new(amount)
  def to_decimal(amount) when is_float(amount), do: Decimal.from_float(amount)

  def to_decimal(amount) when is_binary(amount) do
    case Decimal.parse(amount) do
      {%Decimal{} = decimal, ""} -> decimal
      _ -> raise ArgumentError, "not a valid amount: #{inspect(amount)}"
    end
  end

  @doc """
  A measure's value as text for display, without trailing zeros and without an exponent: `5.00` shows as "5" and `0.10` as "0.1". Takes a decimal, float or integer, and gives nil for nil.

      iex> Bonfire.Quantify.Measure.display_value(Decimal.new("5.00"))
      "5"
      iex> Bonfire.Quantify.Measure.display_value(0.1)
      "0.1"
  """
  def display_value(nil), do: nil

  def display_value(value) do
    value |> to_decimal() |> Decimal.normalize() |> Decimal.to_string(:normal)
  end

  @doc "Copy the attributes of a measure required to create a new one."
  def copy(measure) do
    Bonfire.Common.Utils.maybe(
      measure,
      &Map.take(&1, [:has_numerical_value, :unit_id, :creator_id])
    )
  end

  def validate_changeset(
        %__MODULE__{} = measure \\ %__MODULE__{},
        attrs
      ) do
    measure
    |> Changeset.cast(attrs, @cast)
    |> Changeset.validate_required(@required)
    |> common_changeset()
  end

  def create_changeset(
        creator,
        %Unit{} = unit,
        attrs
      ) do
    validate_changeset(attrs)
    |> Changeset.change(
      creator_id: e(creator, :id, nil),
      unit_id: unit.id,
      is_public: true
    )
    # `is_public` is only set above, after the `change_public/1` of `validate_changeset/2` has run, so apply it again to set `published_at`
    |> change_public()
  end

  def update_changeset(%__MODULE__{} = measure, attrs) do
    measure
    |> Changeset.cast(attrs, @cast)
    |> common_changeset()
  end

  defp common_changeset(changeset) do
    changeset
    |> change_public()
    |> change_disabled()
  end
end
