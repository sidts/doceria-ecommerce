defmodule Doceria.Accounts.UserNotifier do
  @moduledoc """
  E-mails da conta: confirmação de cadastro, recuperação de senha e troca
  de e-mail. Saem em nome da loja, com o e-mail de contato da config.
  """
  import Swoosh.Email

  alias Doceria.Mailer

  defp deliver(recipient, subject, body) do
    store = Application.fetch_env!(:doceria, :store)

    email =
      new()
      |> to(recipient)
      |> from({store[:name], store[:email]})
      |> subject(subject)
      |> text_body(body)

    with {:ok, _metadata} <- Mailer.deliver(email) do
      {:ok, email}
    end
  end

  @doc "Link para confirmar o e-mail depois do cadastro."
  def deliver_confirmation_instructions(user, url) do
    deliver(user.email, "Confirme seu e-mail", """
    Oi, #{first_name(user)}!

    Que bom ter você por aqui. Para ativar sua conta, confirme seu e-mail
    neste link:

    #{url}

    Se não foi você que criou a conta, é só ignorar este e-mail.

    Marília
    """)
  end

  @doc "Link para criar uma senha nova."
  def deliver_reset_password_instructions(user, url) do
    deliver(user.email, "Crie uma senha nova", """
    Oi, #{first_name(user)}!

    Recebi um pedido para trocar a senha da sua conta. Para criar uma senha
    nova, use este link (ele vale por 24 horas):

    #{url}

    Se não foi você que pediu, é só ignorar este e-mail: sua senha continua
    a mesma.

    Marília
    """)
  end

  @doc "Link para confirmar o novo e-mail da conta."
  def deliver_update_email_instructions(user, url) do
    deliver(user.email, "Confirme seu novo e-mail", """
    Oi, #{first_name(user)}!

    Para trocar o e-mail da sua conta para este endereço, use este link:

    #{url}

    Se não foi você que pediu, é só ignorar este e-mail.

    Marília
    """)
  end

  defp first_name(%{name: name}) when is_binary(name) and name != "" do
    name |> String.split() |> List.first()
  end

  defp first_name(_user), do: "tudo bem"
end
