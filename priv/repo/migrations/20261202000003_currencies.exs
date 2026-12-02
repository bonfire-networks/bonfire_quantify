defmodule Bonfire.Quantify.Repo.Migrations.Currencies do
  @moduledoc false
  use Ecto.Migration

  # the virtual and its one fixed pointer, and the unique index on the symbol of the units filed under it
  def up, do: Bonfire.Quantify.Currencies.Migration.migrate_currencies(:up)
  def down, do: Bonfire.Quantify.Currencies.Migration.migrate_currencies(:down)
end
