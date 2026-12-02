defmodule Bonfire.Quantify.GraphQL.Hydration do
  # alias Bonfire.API.GraphQL.CommonResolver

  def hydrate() do
    %{
      # FIXME
      # unit_context: [
      #   resolve_type: &CommonResolver.resolve_context_type/2
      # ],
      unit: %{
        # FIXME
        canonical_url: [
          resolve: &Bonfire.API.GraphQL.CommonResolver.canonical_url_edge/3
        ]
        # in_scope_of: [
        #   resolve: &CommonResolver.context_edge/3
        # ]
      },
      measure: %{
        canonical_url: [
          resolve: &Bonfire.API.GraphQL.CommonResolver.canonical_url_edge/3
        ],
        has_unit: [
          resolve: &Bonfire.Quantify.Measures.GraphQL.has_unit_edge/3
        ],
        # stored as an exact decimal, and the API still returns a number
        has_numerical_value: [
          resolve: &Bonfire.Quantify.Measures.GraphQL.has_numerical_value_edge/3
        ]
      },
      measurement_query: %{
        units: [
          resolve: &Bonfire.Quantify.Units.GraphQL.all_units/2
        ],
        units_pages: [
          resolve: &Bonfire.Quantify.Units.GraphQL.units/2
        ],
        unit: [
          resolve: &Bonfire.Quantify.Units.GraphQL.unit/2
        ],
        measures_pages: [
          resolve: &Bonfire.Quantify.Measures.GraphQL.measures_pages/2
        ],
        # all_measures: [
        #   resolve: &Bonfire.Quantify.Measures.GraphQL.all_measures/2
        # ],
        measure: [
          resolve: &Bonfire.Quantify.Measures.GraphQL.measure/2
        ]
      },
      measurement_mutation: %{
        create_unit: [
          resolve: &Bonfire.Quantify.Units.GraphQL.create_unit/2
        ],
        update_unit: [
          resolve: &Bonfire.Quantify.Units.GraphQL.update_unit/2
        ],
        delete_unit: [
          resolve: &Bonfire.Quantify.Units.GraphQL.delete_unit/2
        ]
      }
    }
  end
end
