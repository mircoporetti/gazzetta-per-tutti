defmodule GazzettaPerTuttiWeb.FeedControllerTest do
  use GazzettaPerTuttiWeb.ConnCase

  import Mox
  import GazzettaPerTutti.ActsFixtures

  alias GazzettaPerTutti.ActRepository.Postgres
  alias GazzettaPerTutti.GazzettaMock
  alias GazzettaPerTutti.SummarizerMock

  setup :verify_on_exit!

  defp published_in_gazzetta(acts, explanation \\ explanation()) do
    stub(GazzettaMock, :recent_acts, fn -> {:ok, acts} end)
    stub(GazzettaMock, :full_text, fn _act -> {:ok, "Testo"} end)
    stub(SummarizerMock, :summarize, fn _act, _text -> {:ok, explanation} end)
    {:ok, _} = GazzettaPerTutti.check_new_acts()
  end

  # Parsing with xmerl also proves the feed is well-formed XML.
  defp feed(conn, path) do
    conn = get(conn, path)
    assert response_content_type(conn, :xml) =~ "application/rss+xml"

    {doc, _rest} =
      conn |> response(200) |> :binary.bin_to_list() |> :xmerl_scan.string(quiet: true)

    doc
  end

  defp texts(doc, xpath) do
    for {:xmlText, _, _, _, value, _} <- :xmerl_xpath.string(String.to_charlist(xpath), doc),
        do: to_string(value)
  end

  test "a feed reader gets the explained laws, with a link to the official text", %{conn: conn} do
    published_in_gazzetta(
      [law()],
      explanation("Cambiano le regole per la plastica riciclata.", [
        "Le aziende possono usare più plastica riciclata."
      ])
    )

    doc = feed(conn, ~p"/feed.xml")

    assert texts(doc, "/rss/channel/title/text()") == ["Gazzetta per tutti"]
    assert [icon] = texts(doc, "/rss/channel/image/url/text()")
    assert icon =~ ~r"/images/icon-144(-[0-9a-f]+)?\.png"

    assert texts(doc, "//item/title/text()") == [
             "Decreto legislativo: Materiali di plastica riciclata a contatto con gli alimenti."
           ]

    assert texts(doc, "//item/link/text()") == [
             "https://www.gazzettaufficiale.it/eli/id/2026/10/30/26G00217/SG"
           ]

    assert texts(doc, "//item/pubDate/text()") == ["Fri, 30 Oct 2026 00:00:00 +0000"]

    assert [description] = texts(doc, "//item/description/text()")
    assert description =~ "<p>Cambiano le regole per la plastica riciclata.</p>"
    assert description =~ "<li>Le aziende possono usare più plastica riciclata.</li>"
  end

  test "a feed reader gets the plain headline as the item's title, when there is one", %{
    conn: conn
  } do
    published_in_gazzetta(
      [law()],
      explanation("Cambiano le regole.", [], "Più plastica riciclata negli imballaggi del cibo")
    )

    assert texts(feed(conn, ~p"/feed.xml"), "//item/title/text()") == [
             "Decreto legislativo: Più plastica riciclata negli imballaggi del cibo"
           ]
  end

  test "acts still waiting for their explanation are left out", %{conn: conn} do
    published_in_gazzetta([law()])
    Postgres.insert_new([law(code: "26G00230", published_on: ~D[2026-11-02])])

    assert texts(feed(conn, ~p"/feed.xml"), "//item/link/text()") == [
             "https://www.gazzettaufficiale.it/eli/id/2026/10/30/26G00217/SG"
           ]
  end

  test "has only laws by default, and every act with ?atti=tutti", %{conn: conn} do
    published_in_gazzetta([law(), ministerial_decree()])

    assert [_law] = texts(feed(conn, ~p"/feed.xml"), "//item/title/text()")
    assert [_decree, _law] = texts(feed(conn, ~p"/feed.xml?atti=tutti"), "//item/title/text()")
  end

  test "special characters in an act don't break the feed", %{conn: conn} do
    published_in_gazzetta(
      [law(title: "Norme su <imballaggi> & \"plastica\".")],
      explanation("Regole per A & B <nuove>.")
    )

    doc = feed(conn, ~p"/feed.xml")

    assert texts(doc, "//item/title/text()") == [
             ~s(Decreto legislativo: Norme su <imballaggi> & "plastica".)
           ]

    assert [description] = texts(doc, "//item/description/text()")
    assert description =~ "<p>Regole per A &amp; B &lt;nuove&gt;.</p>"
  end
end
