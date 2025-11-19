defmodule FocusToolWeb.PageController do
  use FocusToolWeb, :controller

  def home(conn, _params) do
    render(conn, :home)
  end
end
