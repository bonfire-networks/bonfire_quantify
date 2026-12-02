defmodule Bonfire.Quantify.Unit do
  use Needle.Pointable,
    otp_app: :bonfire_quantify,
    source: "measurement_unit",
    table_id: "3N1TF0RMEASVRES0RQVANT1T1E"

  import Bonfire.Common.Repo.Utils, only: [change_public: 1, change_disabled: 1]
  use Bonfire.Common.E

  alias Ecto.Changeset
  alias Bonfire.Common.Utils
  alias Needle.Pointer
  @user Application.compile_env!(:bonfire, :user_schema)

  # alias Bonfire.Quantify.Unit

  # @type t :: %__MODULE__{}

  pointable_schema do
    field(:label, :string)
    field(:symbol, :string)

    field(:is_public, :boolean, virtual: true)
    field(:published_at, :utc_datetime_usec)
    field(:is_disabled, :boolean, virtual: true, default: false)
    field(:disabled_at, :utc_datetime_usec)
    field(:deleted_at, :utc_datetime_usec)

    belongs_to(:creator, @user)
    belongs_to(:context, Pointer)

    timestamps(inserted_at: false)
  end

  @required ~w(label symbol)a
  @cast @required ++ ~w(is_disabled is_public)a

  def create_changeset(
        creator,
        attrs
      ) do
    %Bonfire.Quantify.Unit{}
    |> Changeset.cast(attrs, @cast)
    |> Changeset.validate_required(@required)
    |> Changeset.change(
      creator_id: e(creator, :id, nil),
      is_public: true
    )
    |> common_changeset()
  end

  @doc "A unit for a currency: its symbol is the ISO 4217 code, and its context is the fixed pointer for currencies. Only this changeset can file a unit under that context."
  def create_currency_changeset(creator, code, name) when is_binary(code) and is_binary(name) do
    creator
    |> create_changeset(%{label: name, symbol: code})
    |> Changeset.put_change(:context_id, Bonfire.Quantify.Currencies.id())
    |> Changeset.unique_constraint(:symbol, name: :measurement_unit_currency_symbol_index)
  end

  def create_changeset(
        creator,
        %{id: _} = context,
        attrs
      ) do
    %Bonfire.Quantify.Unit{}
    |> Changeset.cast(attrs, @cast)
    |> Changeset.validate_required(@required)
    |> Changeset.change(
      creator_id: e(creator, :id, nil),
      context_id: context.id,
      is_public: true
    )
    |> common_changeset()
  end

  def update_changeset(%Bonfire.Quantify.Unit{} = unit, attrs) do
    unit
    |> Changeset.cast(attrs, @cast)
    |> common_changeset()
  end

  defp common_changeset(changeset) do
    changeset
    |> refuse_currency_context()
    |> change_public()
    |> change_disabled()
  end

  defp refuse_currency_context(changeset) do
    if Changeset.get_change(changeset, :context_id) == Bonfire.Quantify.Currencies.id() do
      Changeset.add_error(changeset, :context_id, "is reserved for currencies")
    else
      changeset
    end
  end
end
