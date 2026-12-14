defmodule GazzettaPerTuttiWeb.FeedController do
  use GazzettaPerTuttiWeb, :controller

  alias GazzettaPerTuttiWeb.FeedXML

  @items 50

  def show(conn, params) do
    only_laws = params["atti"] != "tutti"
    acts = GazzettaPerTutti.list_acts(limit: @items, only_laws: only_laws, only_explained: true)

    conn
    |> put_resp_content_type("application/rss+xml")
    |> send_resp(200, FeedXML.rss(acts, only_laws: only_laws, self_url: current_url(conn)))
  end
end
