defmodule BackendWeb.Parsers do
  @moduledoc """
  Wraps `Plug.Parsers` so malformed JSON is returned as a JSON 400 response
  instead of crashing the request process.
  """

  @behaviour Plug

  @impl true
  def init(opts), do: Plug.Parsers.init(opts)

  @impl true
  def call(conn, opts) do
    Plug.Parsers.call(conn, opts)
  rescue
    _error in Plug.Parsers.ParseError ->
      body =
        Jason.encode!(%{
          error: %{code: "invalid_json", message: "Malformed JSON request body"}
        })

      conn
      |> Plug.Conn.put_resp_content_type("application/json")
      |> Plug.Conn.send_resp(400, body)
      |> Plug.Conn.halt()
  end
end
