defmodule FocusToolWeb.Router do
  use FocusToolWeb, :router

  pipeline :browser do
    plug :accepts, ["html"]
    plug :fetch_session
    plug :fetch_live_flash
    plug :put_root_layout, html: {FocusToolWeb.Layouts, :root}
    plug :protect_from_forgery
    plug :put_secure_browser_headers
  end

  scope "/", FocusToolWeb do
    pipe_through :browser

    live "/", FocusLive, :index
  end
end
