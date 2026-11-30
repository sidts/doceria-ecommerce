defmodule Doceria.Accounts do
  @moduledoc """
  Contexto de usuários da loja.
  """
  alias Doceria.Accounts.User
  alias Doceria.Repo

  def get_user!(id), do: Repo.get!(User, id)

  def get_user_by_email(email) when is_binary(email), do: Repo.get_by(User, email: email)

  def admin?(%User{role: role}), do: role == :admin
end
