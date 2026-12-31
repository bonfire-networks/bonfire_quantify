# SPDX-License-Identifier: AGPL-3.0-only
defmodule Bonfire.Quantify.Units do
  import Untangle
  alias Bonfire.Common.Utils
  alias Bonfire.Quantify.Unit
  alias Bonfire.Quantify.Units.Queries

  import Bonfire.Common.Config, only: [repo: 0]
  # @user Application.compile_env!(:bonfire, :user_schema)

  # TODO: incoming federation is disabled until that of ValueFlows is refactored, as `ap_receive_activity/3` goes through `ValueFlows.Util.Federation`: not registered, so these types are handled like any other we do not model
  # @behaviour Bonfire.Federate.ActivityPub.FederationModules
  # def federation_module, do: ["Unit", "om2:Unit"]

  def cursor(), do: &[&1.id]
  def test_cursor(), do: &[&1["id"]]

  @doc """
  Retrieves a single collection by arbitrary filters.
  Used by:
  * Item queries
  * ActivityPub integration
  * Various parts of the codebase that need to query for collections (inc. tests)
  """
  def one(filters), do: repo().single(Queries.query(Unit, filters))

  @doc """
  Retrieves a list of collections by arbitrary filters.
  Used by:
  * Various parts of the codebase that need to query for collections (inc. tests)
  """
  def many(filters \\ []), do: {:ok, repo().many(Queries.query(Unit, filters))}

  def get_or_create(unit, user \\ nil)

  def get_or_create(unit, user) when is_binary(unit) do
    # during federation we store nested objects like Units in the Process dictionary for re-use
    # unit =
    # its own name: rebinding `unit` lost the label, so the lookup and create below got nil when nothing was cached
    # case ProcessTree.get("uri_object:#{unit}", false) do
    # the second argument is a keyword list of options
    cached =
      case ProcessTree.get("uri_object:#{unit}", default: false) do
        false ->
          nil

        nested_object ->
          info(nested_object, "retrieved Unit from Process dict")
          {:ok, nested_object}
      end

    # with {:error, _} <- unit || one(label_or_symbol: unit),
    with {:error, _} <- cached || one(label_or_symbol: unit),
         {:error, e} <-
           Bonfire.Quantify.Units.create(user, %{label: unit, symbol: unit}) do
      error(e)
      nil
    else
      {:ok, unit} ->
        {:ok, unit}
    end
  end

  def get_or_create(
        %{canonical_url: _id, label: label, symbol: symbol},
        user
      ) do
    # TODO: lookup by canonicalURL for federated units
    with {:error, _} <- one(symbol: symbol),
         {:error, _} <- one(label: label),
         {:error, e} <-
           Bonfire.Quantify.Units.create(user, %{label: label, symbol: symbol}) do
      error(e)
      nil
    else
      {:ok, unit} ->
        {:ok, unit}
    end
  end

  @doc """
  Finds, or creates, the one unit of a currency, given its ISO 4217 code (a string or atom, in any case) or a `%Cldr.Currency{}`. The unit's symbol is the upper case code and its context is the fixed pointer for currencies (`Bonfire.Quantify.Currencies`). Its label is the currency's name: the struct's `name`, or the name found for the code. A unit made from free text with the same symbol is a different unit.
  """
  @spec get_or_create_currency(String.t() | atom | Cldr.Currency.t(), any()) ::
          {:ok, Unit.t()} | {:error, any()}
  def get_or_create_currency(currency, creator \\ nil)

  def get_or_create_currency(%Cldr.Currency{code: code, name: name}, creator) do
    find_or_create_currency(to_string(code), name, creator)
  end

  def get_or_create_currency(code, creator) do
    with {:ok, code} <- Money.validate_currency(code) do
      code = to_string(code)

      # the name is only looked up when the unit does not exist yet
      find_or_create_currency(code, nil, creator)
    end
  end

  @doc "Whether the unit is the unit of a currency."
  def currency?(%Unit{context_id: context_id}),
    do: context_id == Bonfire.Quantify.Currencies.id()

  defp find_or_create_currency(code, name, creator) do
    context_id = Bonfire.Quantify.Currencies.id()

    case one(symbol: code, context_id: context_id) do
      {:ok, unit} ->
        {:ok, unit}

      {:error, :not_found} ->
        case repo().insert(
               Unit.create_currency_changeset(creator, code, name || currency_name(code))
             ) do
          {:ok, unit} ->
            {:ok, unit}

          {:error, %Ecto.Changeset{errors: [symbol: _]}} ->
            # another process made it first
            one(symbol: code, context_id: context_id)

          {:error, e} ->
            {:error, e}
        end
    end
  end

  defp currency_name(code) do
    case Money.Currency.currency_for_code(code) do
      {:ok, %{name: name}} when is_binary(name) -> name
      _ -> code
    end
  end

  ## mutations

  @spec create(any(), attrs :: map) :: {:ok, Unit.t()} | {:error, Changeset.t()}
  def create(creator, attrs) when is_map(attrs) do
    #
    repo().transact_with(fn ->
      with {:ok, unit} <- insert_unit(creator, attrs) do
        Utils.maybe_apply(Bonfire.Social.Objects, :publish, [
          creator,
          :create,
          unit,
          attrs,
          __MODULE__
        ])

        {:ok, unit}
      end
    end)
  end

  @spec create(any(), context :: any, attrs :: map) ::
          {:ok, Unit.t()} | {:error, Changeset.t()}
  def create(creator, context, attrs) when is_map(attrs) do
    repo().transact_with(fn ->
      with {:ok, unit} <- insert_unit(creator, context, attrs) do
        Utils.maybe_apply(Bonfire.Social.Objects, :publish, [
          creator,
          :create,
          unit,
          attrs,
          __MODULE__
        ])

        {:ok, unit}
      end
    end)
  end

  defp insert_unit(creator, attrs) do
    repo().insert(Unit.create_changeset(creator, attrs))
  end

  defp insert_unit(creator, context, attrs) do
    repo().insert(Unit.create_changeset(creator, context, attrs))
  end

  # TODO: take the user who is performing the update
  @spec update(%Unit{}, attrs :: map) ::
          {:ok, Bonfire.Quantify.Unit.t()} | {:error, Changeset.t()}
  def update(%Unit{} = unit, attrs) do
    repo().update(Unit.update_changeset(unit, attrs))
  end

  def soft_delete(%Unit{} = unit) do
    repo().transact_with(fn ->
      with {:ok, unit} <- Bonfire.Common.Repo.Delete.soft_delete(unit) do
        # :ok <- publish(unit, :deleted) do
        {:ok, unit}
      end
    end)
  end

  def ap_publish_activity(subject, activity_name, thing) do
    if federation = Bonfire.Common.Extend.maybe_module(ValueFlows.Util.Federation) do
      federation.ap_publish_activity(
        subject,
        activity_name,
        :unit,
        thing,
        1,
        []
      )
    else
      {:error, :not_found}
    end
  end

  def ap_receive_activity(creator, activity, object) do
    if federation = Bonfire.Common.Extend.maybe_module(ValueFlows.Util.Federation) do
      federation.ap_receive_activity(
        creator,
        activity,
        object,
        &create/2
      )
    else
      {:error, :not_found}
    end
  end
end
