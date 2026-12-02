defmodule Bonfire.Quantify.MeasureValueTest do
  use Bonfire.Quantify.DataCase, async: true

  alias Bonfire.Quantify.Measure

  doctest Bonfire.Quantify.Measure

  describe "display_value" do
    test "drops trailing zeros of a decimal" do
      assert Measure.display_value(Decimal.new("5.00")) == "5"
      assert Measure.display_value(Decimal.new("0.10")) == "0.1"
      assert Measure.display_value(Decimal.new("100.250")) == "100.25"
    end

    test "does not use an exponent for a whole number with trailing zeros" do
      assert Measure.display_value(Decimal.new("500")) == "500"
      assert Measure.display_value(Decimal.new("1E+3")) == "1000"
    end

    test "accepts a float or an integer" do
      assert Measure.display_value(5.0) == "5"
      assert Measure.display_value(0.1) == "0.1"
      assert Measure.display_value(42) == "42"
      assert Measure.display_value(-3) == "-3"
    end

    test "nothing to show gives nil" do
      assert Measure.display_value(nil) == nil
    end
  end

  describe "to_decimal" do
    test "casts integers, floats and strings exactly" do
      assert Decimal.equal?(Measure.to_decimal(3), 3)
      assert Measure.to_decimal(0.1) == Decimal.new("0.1")
      assert Measure.to_decimal("2.50") == Decimal.new("2.50")
      assert Measure.to_decimal(Decimal.new("1")) == Decimal.new("1")
    end
  end
end
