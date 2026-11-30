defmodule Doceria.Accounts.UserTest do
  use Doceria.DataCase, async: true

  alias Doceria.Accounts.User

  @valid %{name: "Maria", email: "maria@example.com", phone: "(11) 99999-0000"}

  test "profile_changeset/2 aceita dados válidos e usa :customer como papel padrão" do
    changeset = User.profile_changeset(%User{}, @valid)
    assert changeset.valid?
    assert {:ok, user} = Repo.insert(changeset)
    assert user.role == :customer
  end

  test "profile_changeset/2 exige nome e e-mail válido" do
    changeset = User.profile_changeset(%User{}, %{email: "sem-arroba"})

    assert %{name: ["can't be blank"], email: ["deve ser um e-mail válido"]} =
             errors_on(changeset)
  end

  test "e-mail é único sem diferenciar maiúsculas" do
    {:ok, _} = Repo.insert(User.profile_changeset(%User{}, @valid))

    changeset = User.profile_changeset(%User{}, %{@valid | email: "MARIA@example.com"})
    assert {:error, changeset} = Repo.insert(changeset)
    assert "has already been taken" in errors_on(changeset).email
  end

  test "role_changeset/2 só aceita papéis conhecidos" do
    assert User.role_changeset(%User{}, %{role: "admin"}).valid?
    refute User.role_changeset(%User{}, %{role: "dono"}).valid?
  end
end
