defmodule Doceria.Payments.PaymentMethodTest do
  use Doceria.DataCase, async: true

  alias Doceria.Accounts.User
  alias Doceria.Payments.PaymentMethod

  setup do
    {:ok, user} =
      %User{}
      |> User.profile_changeset(%{name: "Ana", email: "ana@example.com"})
      |> Repo.insert()

    %{user: user}
  end

  defp attrs(user, overrides \\ %{}) do
    Map.merge(
      %{
        user_id: user.id,
        gateway_token: "tok_#{System.unique_integer([:positive])}",
        brand: "visa",
        last4: "4242",
        exp_month: 12,
        exp_year: 2030
      },
      overrides
    )
  end

  test "salva cartão com dados válidos", %{user: user} do
    assert {:ok, %PaymentMethod{}} =
             %PaymentMethod{} |> PaymentMethod.changeset(attrs(user)) |> Repo.insert()
  end

  test "valida últimos 4 dígitos e mês", %{user: user} do
    changeset =
      PaymentMethod.changeset(%PaymentMethod{}, attrs(user, %{last4: "42", exp_month: 13}))

    assert %{last4: ["deve ter 4 dígitos"], exp_month: [_]} = errors_on(changeset)
  end

  test "permite só um cartão padrão por usuário", %{user: user} do
    {:ok, _} =
      %PaymentMethod{} |> PaymentMethod.changeset(attrs(user, %{default: true})) |> Repo.insert()

    assert {:error, changeset} =
             %PaymentMethod{}
             |> PaymentMethod.changeset(attrs(user, %{default: true}))
             |> Repo.insert()

    assert %{default: ["já existe um cartão padrão"]} = errors_on(changeset)
  end

  test "expired?/2" do
    card = %PaymentMethod{exp_month: 3, exp_year: 2027}
    refute PaymentMethod.expired?(card, ~D[2027-03-31])
    assert PaymentMethod.expired?(card, ~D[2027-04-01])
  end
end
