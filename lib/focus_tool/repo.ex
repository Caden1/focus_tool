defmodule FocusTool.Repo do
  use Ecto.Repo,
    otp_app: :focus_tool,
    adapter: Ecto.Adapters.Postgres
end
