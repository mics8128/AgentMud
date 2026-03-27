defmodule AgentMudWeb.PageController do
  use AgentMudWeb, :controller

  def home(conn, _params) do
    render(conn, :home)
  end
end
