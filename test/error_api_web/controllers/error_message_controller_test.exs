defmodule ErrorApiWeb.ErrorMessageControllerTest do
  use ErrorApiWeb.ConnCase

  import ErrorApi.ErrorsFixtures

  alias ErrorApi.Errors.ErrorMessage

  @create_attrs %{
    description: "some description",
    error_code: "some error_code"
  }
  @update_attrs %{
    description: "some updated description",
    error_code: "some updated error_code"
  }
  @invalid_attrs %{description: nil, error_code: nil}

  setup %{conn: conn} do
    {:ok, conn: put_req_header(conn, "accept", "application/json")}
  end

  describe "index" do
    test "lists all error_messages", %{conn: conn} do
      conn = get(conn, ~p"/api/error_messages")
      assert json_response(conn, 200)["data"] == []
    end
  end

  describe "create error_message" do
    test "renders error_message when data is valid", %{conn: conn} do
      conn = post(conn, ~p"/api/error_messages", error_message: @create_attrs)
      assert %{"id" => id} = json_response(conn, 201)["data"]

      conn = get(conn, ~p"/api/error_messages/#{id}")

      assert %{
               "id" => ^id,
               "description" => "some description",
               "error_code" => "some error_code"
             } = json_response(conn, 200)["data"]
    end

    test "renders errors when data is invalid", %{conn: conn} do
      conn = post(conn, ~p"/api/error_messages", error_message: @invalid_attrs)
      assert json_response(conn, 422)["errors"] != %{}
    end
  end

  describe "update error_message" do
    setup [:create_error_message]

    test "renders error_message when data is valid", %{conn: conn, error_message: %ErrorMessage{id: id} = error_message} do
      conn = put(conn, ~p"/api/error_messages/#{error_message}", error_message: @update_attrs)
      assert %{"id" => ^id} = json_response(conn, 200)["data"]

      conn = get(conn, ~p"/api/error_messages/#{id}")

      assert %{
               "id" => ^id,
               "description" => "some updated description",
               "error_code" => "some updated error_code"
             } = json_response(conn, 200)["data"]
    end

    test "renders errors when data is invalid", %{conn: conn, error_message: error_message} do
      conn = put(conn, ~p"/api/error_messages/#{error_message}", error_message: @invalid_attrs)
      assert json_response(conn, 422)["errors"] != %{}
    end
  end

  describe "delete error_message" do
    setup [:create_error_message]

    test "deletes chosen error_message", %{conn: conn, error_message: error_message} do
      conn = delete(conn, ~p"/api/error_messages/#{error_message}")
      assert response(conn, 204)

      assert_error_sent 404, fn ->
        get(conn, ~p"/api/error_messages/#{error_message}")
      end
    end
  end

  defp create_error_message(_) do
    error_message = error_message_fixture()
    %{error_message: error_message}
  end
end
