defmodule ErrorApi.ErrorsTest do
  use ErrorApi.DataCase

  alias ErrorApi.Errors

  describe "error_messages" do
    alias ErrorApi.Errors.ErrorMessage

    import ErrorApi.ErrorsFixtures

    @invalid_attrs %{description: nil, error_code: nil}

    test "list_error_messages/0 returns all error_messages" do
      error_message = error_message_fixture()
      assert Errors.list_error_messages() == [error_message]
    end

    test "get_error_message!/1 returns the error_message with given id" do
      error_message = error_message_fixture()
      assert Errors.get_error_message!(error_message.id) == error_message
    end

    test "create_error_message/1 with valid data creates a error_message" do
      valid_attrs = %{description: "some description", error_code: "some error_code"}

      assert {:ok, %ErrorMessage{} = error_message} = Errors.create_error_message(valid_attrs)
      assert error_message.description == "some description"
      assert error_message.error_code == "some error_code"
    end

    test "create_error_message/1 with invalid data returns error changeset" do
      assert {:error, %Ecto.Changeset{}} = Errors.create_error_message(@invalid_attrs)
    end

    test "update_error_message/2 with valid data updates the error_message" do
      error_message = error_message_fixture()
      update_attrs = %{description: "some updated description", error_code: "some updated error_code"}

      assert {:ok, %ErrorMessage{} = error_message} = Errors.update_error_message(error_message, update_attrs)
      assert error_message.description == "some updated description"
      assert error_message.error_code == "some updated error_code"
    end

    test "update_error_message/2 with invalid data returns error changeset" do
      error_message = error_message_fixture()
      assert {:error, %Ecto.Changeset{}} = Errors.update_error_message(error_message, @invalid_attrs)
      assert error_message == Errors.get_error_message!(error_message.id)
    end

    test "delete_error_message/1 deletes the error_message" do
      error_message = error_message_fixture()
      assert {:ok, %ErrorMessage{}} = Errors.delete_error_message(error_message)
      assert_raise Ecto.NoResultsError, fn -> Errors.get_error_message!(error_message.id) end
    end

    test "change_error_message/1 returns a error_message changeset" do
      error_message = error_message_fixture()
      assert %Ecto.Changeset{} = Errors.change_error_message(error_message)
    end
  end
end
