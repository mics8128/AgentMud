defmodule AgentMudWeb.PageHTML do
  @moduledoc """
  This module contains pages rendered by PageController.

  See the `page_html` directory for all templates available.
  """
  use AgentMudWeb, :html

  embed_templates "page_html/*"
end
