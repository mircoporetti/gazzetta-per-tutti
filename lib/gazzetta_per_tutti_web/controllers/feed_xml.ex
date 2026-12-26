defmodule GazzettaPerTuttiWeb.FeedXML do
  @moduledoc "RSS 2.0 feed of the explained acts."

  use GazzettaPerTuttiWeb, :verified_routes

  alias GazzettaPerTutti.Act

  def rss(acts, only_laws: only_laws, self_url: self_url) do
    home = if only_laws, do: url(~p"/"), else: url(~p"/?atti=tutti")

    title =
      if only_laws, do: "Gazzetta per tutti", else: "Gazzetta per tutti · Tutti gli atti"

    [
      ~s(<?xml version="1.0" encoding="UTF-8"?>\n),
      ~s(<rss version="2.0" xmlns:atom="http://www.w3.org/2005/Atom">),
      "<channel>",
      tag("title", title),
      tag("link", home),
      tag("description", "Le nuove norme della Gazzetta Ufficiale, spiegate semplici."),
      tag("language", "it"),
      ~s(<atom:link href="#{escape(self_url)}" rel="self" type="application/rss+xml"/>),
      # RSS 2.0 allows images up to 144 pixels wide; title and link must match the channel's.
      "<image>",
      tag("url", url(~p"/images/icon-144.png")),
      tag("title", title),
      tag("link", home),
      "</image>",
      Enum.map(acts, &item/1),
      "</channel>",
      "</rss>"
    ]
  end

  defp item(%Act{} = act) do
    [
      "<item>",
      tag("title", "#{act.type}: #{act.headline || act.title}"),
      tag("link", act.url),
      ~s(<guid isPermaLink="true">#{escape(act.url)}</guid>),
      tag("pubDate", Calendar.strftime(act.published_on, "%a, %d %b %Y 00:00:00 +0000")),
      # The description is HTML, escaped once more to sit inside the XML.
      tag("description", description_html(act)),
      "</item>"
    ]
  end

  defp description_html(%Act{summary: summary, changes: changes}) do
    changes =
      case changes || [] do
        [] -> ""
        list -> "<p>Cosa cambia:</p><ul>#{Enum.map_join(list, &"<li>#{escape(&1)}</li>")}</ul>"
      end

    "<p>#{escape(summary)}</p>#{changes}"
  end

  defp tag(name, value), do: ["<", name, ">", escape(value), "</", name, ">"]

  defp escape(value), do: Plug.HTML.html_escape(value)
end
