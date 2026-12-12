# SPDX-License-Identifier: AGPL-3.0-only
defmodule Bonfire.Quantify.GraphQLTest do
  # ConnCase imports the conn helpers (`user_conn/1`, `grumble_post_key/4`) and `Bonfire.Me.Fake`
  use Bonfire.Quantify.ConnCase, async: true

  import Bonfire.Common.Simulation
  # import CommonsPub.Utils.Simulate
  import Bonfire.Quantify.Test.Faking
  # import CommonsPub.Utils.Trendy

  import Bonfire.Quantify.Simulate
  # alias Bonfire.Quantify.Measures
  alias Bonfire.Quantify.Units

  describe "unit" do
    test "fetches an existing unit by ID" do
      user = fake_user!()
      unit = fake_unit!(user)

      q = unit_query()
      conn = user_conn(user)
      assert_unit(grumble_post_key(q, conn, :unit, %{id: unit.id}))
    end

    test "fails for deleted units" do
      user = fake_user!()
      unit = fake_unit!(user)
      assert {:ok, unit} = Units.soft_delete(unit)

      q = unit_query()
      conn = user_conn(user)
      assert [%{"status" => 404}] = grumble_post_errors(q, conn, %{id: unit.id})
    end

    test "fails if ID is missing" do
      user = fake_user!()
      q = unit_query()
      conn = user_conn(user)
      vars = %{id: Needle.UID.generate()}
      assert [%{"status" => 404}] = grumble_post_errors(q, conn, vars)
    end
  end

  describe "units connection" do
    test "first: 2 gives 2 edges, and after: endCursor gives the following ones" do
      user = fake_user!()
      mine = some(5, fn -> fake_unit!(user).id end)
      conn = user_conn(user)

      all_ids = connection_node_ids(fetch_connection(conn, "units", %{first: 100}))
      assert Enum.all?(mine, &(&1 in all_ids)), "control: all 5 are listed"

      page1 = fetch_connection(conn, "units", %{first: 2})
      assert [%{"cursor" => cursor}, _] = page1["edges"]
      assert is_binary(cursor)
      assert %{"hasNextPage" => true, "endCursor" => end_cursor} = page1["pageInfo"]
      assert connection_node_ids(page1) == Enum.take(all_ids, 2)

      page2 = fetch_connection(conn, "units", %{first: 2, after: end_cursor})
      assert connection_node_ids(page2) == Enum.slice(all_ids, 2, 2)
      assert page2["pageInfo"]["hasPreviousPage"] == true
    end

    test "totalCount counts only the units the user may see" do
      user = fake_user!()
      conn = user_conn(user)
      before_count = fetch_connection(conn, "units", %{first: 1})["pageInfo"]["totalCount"]

      _listed = some(3, fn -> fake_unit!(user) end)
      _unpublished = unpublish!(fake_unit!(user))
      deleted = fake_unit!(user)
      assert {:ok, _} = Units.soft_delete(deleted)

      page = fetch_connection(conn, "units", %{first: 100})
      assert page["pageInfo"]["totalCount"] == before_count + 3
      assert length(page["edges"]) == before_count + 3
      refute deleted.id in connection_node_ids(page)
    end

    test "the unitsPages field is gone" do
      user = fake_user!()
      names = root_query_field_names(user_conn(user))
      assert "units" in names, "control: the connection field is there"
      assert "unit" in names, "control: other fields are listed"
      refute "unitsPages" in names
    end
  end

  describe "create_unit" do
    test "creates a new unit given valid attributes" do
      user = fake_user!()

      q = create_unit_mutation()
      conn = user_conn(user)
      vars = %{unit: unit_input()}
      assert_unit(grumble_post_key(q, conn, :create_unit, vars)["unit"])
    end

    test "creates a new unit with a scope" do
      user = fake_user!()
      context = fake_user!()

      # IO.inspect(Needle.Tables.data(), limit: :infinity)

      q = create_unit_mutation(fields: [in_scope_of: [:__typename]])
      conn = user_conn(user)
      vars = %{unit: Map.put(unit_input(), :in_scope_of, context.id)}
      assert_unit(grumble_post_key(q, conn, :create_unit, vars)["unit"])
    end
  end

  describe "update_unit" do
    test "updates an existing unit" do
      user = fake_user!()
      unit = fake_unit!(user)

      q = update_unit_mutation()
      conn = user_conn(user)
      vars = %{unit: Map.put(unit_input(), "id", unit.id)}
      assert_unit(grumble_post_key(q, conn, :update_unit, vars)["unit"])
    end
  end

  describe "delete_unit" do
    test "deletes an existing unit" do
      user = fake_user!()
      unit = fake_unit!(user)

      q = delete_unit_mutation()
      conn = user_conn(user)
      assert grumble_post_key(q, conn, :delete_unit, %{id: unit.id})
    end

    test "fails to delete a unit if it has dependent measures" do
      user = fake_user!()
      unit = fake_unit!(user)
      _measures = some(5, fn -> fake_measure!(user, unit) end)

      q = delete_unit_mutation()
      conn = user_conn(user)
      assert [%{"status" => 403}] = grumble_post_errors(q, conn, %{id: unit.id})
    end
  end

  describe "measure" do
    test "fetches an existing measure by ID" do
      user = fake_user!()
      unit = fake_unit!(user)
      measure = fake_measure!(user, unit)

      # |> IO.inspect
      q = measure_query()
      conn = user_conn(user)
      assert_measure(grumble_post_key(q, conn, :measure, %{id: measure.id}))
    end
  end

  describe "measures connection" do
    test "first: 2 gives 2 edges, and after: endCursor gives the following ones" do
      user = fake_user!()
      unit = fake_unit!(user)
      mine = some(5, fn -> fake_measure!(user, unit).id end)
      conn = user_conn(user)

      all_ids = connection_node_ids(fetch_connection(conn, "measures", %{first: 100}))
      assert Enum.all?(mine, &(&1 in all_ids)), "control: all 5 are listed"

      page1 = fetch_connection(conn, "measures", %{first: 2})
      assert [%{"cursor" => cursor}, _] = page1["edges"]
      assert is_binary(cursor)
      assert %{"hasNextPage" => true, "endCursor" => end_cursor} = page1["pageInfo"]
      assert connection_node_ids(page1) == Enum.take(all_ids, 2)

      page2 = fetch_connection(conn, "measures", %{first: 2, after: end_cursor})
      assert connection_node_ids(page2) == Enum.slice(all_ids, 2, 2)
      assert page2["pageInfo"]["hasPreviousPage"] == true
    end

    test "totalCount counts only the measures the user may see" do
      user = fake_user!()
      unit = fake_unit!(user)
      conn = user_conn(user)
      before_count = fetch_connection(conn, "measures", %{first: 1})["pageInfo"]["totalCount"]

      _listed = some(3, fn -> fake_measure!(user, unit) end)
      _unpublished = unpublish!(fake_measure!(user, unit))

      page = fetch_connection(conn, "measures", %{first: 100})
      assert page["pageInfo"]["totalCount"] == before_count + 3
      assert length(page["edges"]) == before_count + 3
    end

    test "the measuresPages field is gone" do
      user = fake_user!()
      names = root_query_field_names(user_conn(user))
      assert "measures" in names, "control: the connection field is there"
      assert "measure" in names, "control: other fields are listed"
      refute "measuresPages" in names
    end
  end

  defp fetch_connection(conn, field, vars) do
    query = """
    query test($first: Int, $after: String, $last: Int, $before: String) {
      #{field}(first: $first, after: $after, last: $last, before: $before) {
        edges { cursor node { id } }
        pageInfo { startCursor endCursor hasPreviousPage hasNextPage totalCount }
      }
    }
    """

    assert %{"data" => %{^field => connection}} =
             gql_post_200(conn, %{query: query, variables: vars})

    connection
  end

  # creating always publishes, so a thing the user may not see is made by clearing `published_at`
  defp unpublish!(thing),
    do: Bonfire.Common.Config.repo().update!(Ecto.Changeset.change(thing, published_at: nil))

  defp connection_node_ids(%{"edges" => edges}), do: Enum.map(edges, & &1["node"]["id"])

  defp root_query_field_names(conn) do
    assert %{"data" => %{"__schema" => %{"queryType" => %{"fields" => fields}}}} =
             gql_post_200(conn, %{query: "{ __schema { queryType { fields { name } } } }"})

    Enum.map(fields, & &1["name"])
  end
end
