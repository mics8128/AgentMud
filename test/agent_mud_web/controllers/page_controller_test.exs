defmodule AgentMudWeb.PageControllerTest do
  use AgentMudWeb.ConnCase

  test "GET /", %{conn: conn} do
    conn = get(conn, ~p"/")
    assert html_response(conn, 200) =~ "廢土紀元"
  end
end
