defmodule ErrorApi.ErrorsFixtures do
  @moduledoc """
  This module defines test helpers for creating
  entities via the `ErrorApi.Errors` context.
  """

  @doc """
  Generate a error_message.
  """
  def error_message_fixture(attrs \\ %{}) do
    {:ok, error_message} =
      attrs
      |> Enum.into(%{
        description: "some description",
        error_code: "some error_code"
      })
      |> ErrorApi.Errors.create_error_message()

    error_message
  end
end
