defmodule Bonfire.Quantify.Currencies.Migration do
  @moduledoc false
  import Ecto.Migration
  import Needle.Migration
  require Ecto.Query
  alias Bonfire.Quantify.Currencies

  @unit_table "measurement_unit"
  @index "measurement_unit_currency_symbol_index"

  def migrate_currencies(dir \\ direction())

  def migrate_currencies(:up) do
    migrate_virtual(:up, Currencies)

    {:ok, table_id} = Needle.UID.dump(Currencies.__pointers__(:table_id))
    {:ok, id} = Needle.UID.dump(Currencies.id())

    repo().insert_all(Needle.Pointer.__schema__(:source), [%{id: id, table_id: table_id}],
      on_conflict: :nothing
    )

    {:ok, uuid} = Ecto.UUID.load(id)

    # one unit per currency code
    execute("""
    CREATE UNIQUE INDEX IF NOT EXISTS #{@index} ON #{@unit_table} (symbol) WHERE context_id = '#{uuid}'
    """)
  end

  def migrate_currencies(:down) do
    execute("DROP INDEX IF EXISTS #{@index}")

    # the Pointer schema casts the id itself, so it takes the ULID string, not the dumped binary
    repo().delete_all(Ecto.Query.where(Needle.Pointer, id: ^Currencies.id()))

    migrate_virtual(:down, Currencies)
  end
end
