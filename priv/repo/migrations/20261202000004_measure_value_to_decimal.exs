defmodule Bonfire.Quantify.Repo.Migrations.MeasureValueToDecimal do
  @moduledoc false
  # amounts become exact decimals instead of floats. This rewrites the whole table, once.
  use Ecto.Migration

  @table "measurement_measure"

  def up do
    execute(
      "ALTER TABLE #{@table} ALTER COLUMN has_numerical_value TYPE numeric USING has_numerical_value::numeric"
    )
  end

  def down do
    execute(
      "ALTER TABLE #{@table} ALTER COLUMN has_numerical_value TYPE double precision USING has_numerical_value::double precision"
    )
  end
end
