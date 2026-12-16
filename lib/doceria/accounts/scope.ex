defmodule Doceria.Accounts.Scope do
  @moduledoc """
  Escopo de quem está fazendo a chamada (hoje, o usuário logado ou ninguém).

  Os contextos recebem o escopo como primeiro argumento para filtrar dados
  e checar permissões. Pode ganhar novos campos conforme a loja crescer.
  """

  alias Doceria.Accounts.User

  defstruct user: nil

  @doc "Cria o escopo do usuário dado, ou `nil` se não houver usuário."
  def for_user(%User{} = user), do: %__MODULE__{user: user}
  def for_user(nil), do: nil
end
