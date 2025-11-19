defmodule FocusTool.Application do
  # See https://hexdocs.pm/elixir/Application.html
  # for more information on OTP Applications
  @moduledoc false

  use Application

  @impl true
  def start(_type, _args) do
    children = [
      FocusToolWeb.Telemetry,
      FocusTool.Repo,
      {DNSCluster, query: Application.get_env(:focus_tool, :dns_cluster_query) || :ignore},
      {Phoenix.PubSub, name: FocusTool.PubSub},
      # Start a worker by calling: FocusTool.Worker.start_link(arg)
      # {FocusTool.Worker, arg},
      # Start to serve requests, typically the last entry
      FocusToolWeb.Endpoint
    ]

    # See https://hexdocs.pm/elixir/Supervisor.html
    # for other strategies and supported options
    opts = [strategy: :one_for_one, name: FocusTool.Supervisor]
    Supervisor.start_link(children, opts)
  end

  # Tell Phoenix to update the endpoint configuration
  # whenever the application is updated.
  @impl true
  def config_change(changed, _new, removed) do
    FocusToolWeb.Endpoint.config_change(changed, removed)
    :ok
  end
end
