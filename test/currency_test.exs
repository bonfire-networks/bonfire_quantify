defmodule Bonfire.Quantify.CurrencyTest do
  use Bonfire.Quantify.DataCase, async: true

  import Bonfire.Quantify.Test.Faking
  import Bonfire.Quantify.Simulate

  alias Bonfire.Quantify.Currency
  alias Bonfire.Quantify.Units

  describe "get_or_create_currency" do
    test "asking for the unit of EUR twice gives one unit, with the code as symbol under the currencies context" do
      assert {:ok, unit1} = Units.get_or_create_currency("EUR")
      assert {:ok, unit2} = Units.get_or_create_currency("EUR")

      assert unit1.id == unit2.id
      assert unit1.symbol == "EUR"
      assert unit1.context_id == Bonfire.Quantify.Currencies.id()
    end

    test "a code in lower case or as an atom gives the same unit" do
      assert {:ok, unit} = Units.get_or_create_currency("EUR")
      assert {:ok, lower} = Units.get_or_create_currency("eur")
      assert {:ok, atom} = Units.get_or_create_currency(:EUR)

      assert lower.id == unit.id
      assert atom.id == unit.id
    end

    test "a free-text unit with the symbol EUR is not the currency" do
      user = fake_user!()
      assert {:ok, free_text} = Units.create(user, %{label: "eur", symbol: "EUR"})
      assert {:ok, currency} = Units.get_or_create_currency("EUR")

      assert free_text.id != currency.id
      assert free_text.context_id != Bonfire.Quantify.Currencies.id()
      assert {:ok, again} = Units.get_or_create_currency("EUR")
      assert again.id == currency.id
    end

    test "a currency struct for EUR gives the same unit as the code" do
      assert {:ok, by_code} = Units.get_or_create_currency("EUR")
      assert {:ok, currency} = Cldr.Currency.currency_for_code(:EUR, Bonfire.Common.Localise.Cldr)
      assert {:ok, by_struct} = Units.get_or_create_currency(currency)

      assert by_struct.id == by_code.id
    end

    test "a currency struct for a new currency creates the unit with the struct's name as label" do
      currency = %Cldr.Currency{code: :XTS, name: "Test currency"}
      assert {:ok, unit} = Units.get_or_create_currency(currency)

      assert unit.label == "Test currency"
      assert unit.symbol == "XTS"
      assert unit.context_id == Bonfire.Quantify.Currencies.id()
    end

    test "no other unit can be filed under the currencies context" do
      user = fake_user!()
      context = %{id: Bonfire.Quantify.Currencies.id()}
      attrs = %{label: "Fake euro", symbol: "EUR"}

      assert %Ecto.Changeset{valid?: false} =
               changeset = Bonfire.Quantify.Unit.create_changeset(user, context, attrs)

      assert Keyword.has_key?(changeset.errors, :context_id)
      assert {:error, %Ecto.Changeset{}} = Units.create(user, context, attrs)

      {:ok, unit} = Units.create(user, %{label: "Some unit", symbol: "SU"})

      # an update cannot move a unit into that context either
      changeset = Bonfire.Quantify.Unit.update_changeset(unit, %{context_id: context.id})
      assert Ecto.Changeset.get_change(changeset, :context_id) == nil
    end

    test "an unknown currency code is refused" do
      assert {:error, _} = Units.get_or_create_currency("ZZZZ")
    end
  end

  describe "money and measures" do
    test "10.00 EUR goes to a measure and back, with the same amount and currency" do
      user = fake_user!()
      money = Money.new(:EUR, "10.00")

      assert {:ok, measure} = Currency.to_measure(user, money)
      assert Decimal.equal?(measure.has_numerical_value, 10)
      assert {:ok, fetched} = Bonfire.Quantify.Measures.one(id: measure.id)
      assert {:ok, back} = Currency.to_money(fetched)

      assert back.currency == :EUR
      assert Money.equal?(back, money)
    end

    test "500 JPY, which has no minor unit, goes to a measure and back" do
      user = fake_user!()
      money = Money.new(:JPY, 500)

      assert {:ok, measure} = Currency.to_measure(user, money)
      assert {:ok, fetched} = Bonfire.Quantify.Measures.one(id: measure.id)
      assert {:ok, back} = Currency.to_money(fetched)

      assert back.currency == :JPY
      assert Money.equal?(back, money)
    end

    test "a measure in a unit that is not a currency does not convert to money" do
      user = fake_user!()
      measure = fake_measure!(user)
      assert {:error, _} = Currency.to_money(measure)
    end
  end
end
