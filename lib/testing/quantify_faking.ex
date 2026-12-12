# # SPDX-License-Identifier: AGPL-3.0-only
# needs the GraphQL test helpers, which are not there when the GraphQL extension is not
if Code.ensure_loaded?(Bonfire.API.GraphQL.Test.GraphQLFields) do
  defmodule Bonfire.Quantify.Test.Faking do
    @moduledoc false

    # import ExUnit.Assertions
    import Bonfire.API.GraphQL.Test.GraphQLAssertions
    import Bonfire.API.GraphQL.Test.GraphQLFields

    # import CommonsPub.Utils.Trendy

    # import Grumble
    # in lib so other extensions' tests can use it (another extension's test/support is not compiled); Grumble is a dev/test dependency, not on the code path when this compiles as a dependency, and `import` needs the module at compile time while a remote call doesn't
    defp field(name, set), do: Grumble.field(name, set)
    defp list_type(name, set \\ []), do: Grumble.list_type(name, set)
    defp type!(name, set \\ []), do: Grumble.type!(name, set)
    defp var(name), do: Grumble.var(name)

    alias Bonfire.Quantify.Measure
    alias Bonfire.Quantify.Unit

    # alias Bonfire.Quantify.Measures
    # alias Bonfire.Quantify.Units
    ## Unit
    ### Graphql fields

    def unit_subquery(options \\ []) do
      gen_subquery(:id, :unit, &unit_fields/1, options)
    end

    def unit_query(options \\ []) do
      options = Keyword.put_new(options, :id_type, :id)
      gen_query(:id, &unit_subquery/1, options)
    end

    def unit_fields(extra \\ []) do
      extra ++ ~w(id label symbol)a
    end

    @doc """
    Same as `unit_fields/1`, but with the parameter being nested inside of
    another type.
    """
    def unit_response_fields(extra \\ []) do
      [unit: unit_fields(extra)]
    end

    # TODO: unused since the `unitsPages` field was replaced by the `units` connection
    # def units_query(options \\ []) do
    #   params =
    #     [
    #       after: list_type(:cursor),
    #       before: list_type(:cursor),
    #       limit: :int
    #     ] ++ Keyword.get(options, :params, [])
    #
    #   gen_query(&units_subquery/1, [{:params, params} | options])
    # end
    #
    # def units_subquery(options \\ []) do
    #   args = [
    #     after: var(:after),
    #     before: var(:before),
    #     limit: var(:limit)
    #   ]
    #
    #   page_subquery(
    #     :units_pages,
    #     &unit_fields/1,
    #     [{:args, args} | options]
    #   )
    # end

    def create_unit_mutation(options \\ []) do
      gen_mutation([unit: type!(:unit_create_params)], &create_unit_submutation/1, options)
    end

    def create_unit_submutation(options \\ []) do
      gen_submutation([unit: var(:unit)], :create_unit, &unit_response_fields/1, options)
    end

    def update_unit_mutation(options \\ []) do
      gen_mutation([unit: type!(:unit_update_params)], &update_unit_submutation/1, options)
    end

    def update_unit_submutation(options \\ []) do
      gen_submutation([unit: var(:unit)], :update_unit, &unit_response_fields/1, options)
    end

    def delete_unit_mutation(options \\ []) do
      gen_mutation([id: type!(:id)], &delete_unit_submutation/1, options)
    end

    def delete_unit_submutation(_options \\ []) do
      field(:delete_unit, args: [id: var(:id)])
    end

    ### Unit assertion

    def assert_unit(unit) do
      assert_object(unit, :assert_unit,
        id: &assert_ulid/1,
        label: &assert_binary/1,
        symbol: &assert_binary/1
      )
    end

    def assert_unit(%Unit{} = unit, %{id: _} = unit2) do
      assert_units_eq(unit, unit2)
    end

    def assert_unit(%Unit{} = unit, %{} = unit2) do
      assert_units_eq(unit, assert_unit(unit2))
    end

    def assert_units_eq(%Unit{} = unit, %{} = unit2) do
      assert_maps_eq(unit, unit2, :assert_unit, [:id, :label, :symbol])
      unit2
    end

    # def some_fake_units!(opts \\ %{}, some_arg, users, communities) do
    #   flat_pam_product_some(users, communities, some_arg, &fake_unit!(&1, &2, opts))
    # end
    ## Measures

    def measure_fields(extra \\ []) do
      extra ++ ~w(id has_numerical_value)a
    end

    @doc """
    Same as `measure_fields/1`, but with the parameter being nested inside of
    another type.
    """
    def measure_response_fields(extra \\ []) do
      [measure: measure_fields(extra)]
    end

    def measure_subquery(options \\ []) do
      gen_subquery(:id, :measure, &measure_fields/1, options)
    end

    def measure_query(options \\ []) do
      options = Keyword.put_new(options, :id_type, :id)
      gen_query(:id, &measure_subquery/1, options)
    end

    # TODO: unused since the `measuresPages` field was replaced by the `measures` connection
    # def measures_pages_query(options \\ []) do
    #   params =
    #     [
    #       after: list_type(:cursor),
    #       before: list_type(:cursor),
    #       limit: :int
    #     ] ++ Keyword.get(options, :params, [])
    #
    #   gen_query(&measures_pages_subquery/1, [{:params, params} | options])
    # end
    #
    # def measures_pages_subquery(options \\ []) do
    #   args = [
    #     after: var(:after),
    #     before: var(:before),
    #     limit: var(:limit)
    #   ]
    #
    #   page_subquery(
    #     :measures_pages,
    #     &measure_fields/1,
    #     [{:args, args} | options]
    #   )
    # end

    def create_measure_mutation(options \\ []) do
      gen_mutation(
        [measure: type!(:measure_create_params)],
        &create_measure_submutation/1,
        options
      )
    end

    def create_measure_submutation(options \\ []) do
      gen_submutation(
        [measure: var(:measure)],
        :create_measure,
        &measure_response_fields/1,
        options
      )
    end

    def create_measure_with_unit_mutation(options \\ []) do
      gen_mutation(
        [measure: type!(:measure_create_params), has_unit: type!(:id)],
        &create_measure_with_unit_submutation/1,
        options
      )
    end

    def create_measure_with_unit_submutation(options \\ []) do
      gen_submutation(
        [measure: var(:measure), has_unit: var(:has_unit)],
        :create_measure,
        &measure_response_fields/1,
        options
      )
    end

    def update_measure_mutation(options \\ []) do
      gen_mutation(
        [measure: type!(:measure_update_params)],
        &update_measure_submutation/1,
        options
      )
    end

    def update_measure_submutation(options \\ []) do
      gen_submutation(
        [measure: var(:measure)],
        :update_measure,
        &measure_response_fields/1,
        options
      )
    end

    # a measure read from the database has an exact decimal value
    def assert_measure(%Measure{} = measure) do
      assert_object(Map.from_struct(measure), :assert_measure,
        has_numerical_value: &assert_decimal/1
      )
    end

    # a measure in an API response has its value as a string (the `Decimal` scalar)
    def assert_measure(measure) do
      assert_object(measure, :assert_measure, has_numerical_value: &assert_binary/1)
    end

    def assert_decimal(%Decimal{} = val), do: val

    def assert_decimal(val),
      do: ExUnit.Assertions.flunk("expected a Decimal, got: #{inspect(val)}")

    def assert_measure(%Measure{} = measure, %{} = measure2) do
      assert_measures_eq(measure, assert_measure(measure2))
    end

    def assert_measures_eq(%Measure{} = measure, %{} = measure2) do
      assert_maps_eq(measure, measure2, :assert_measure, [
        :has_numerical_value,
        :published_at,
        :disabled_at
      ])
    end
  end
end
