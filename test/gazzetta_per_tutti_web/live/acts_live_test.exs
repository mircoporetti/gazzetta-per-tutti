defmodule GazzettaPerTuttiWeb.ActsLiveTest do
  use GazzettaPerTuttiWeb.ConnCase

  import Mox
  import Phoenix.LiveViewTest
  import GazzettaPerTutti.ActsFixtures

  alias GazzettaPerTutti.GazzettaMock
  alias GazzettaPerTutti.SummarizerMock

  setup :verify_on_exit!

  defp published_in_gazzetta(acts, explanation \\ explanation()) do
    stub(GazzettaMock, :recent_acts, fn -> {:ok, acts} end)
    stub(GazzettaMock, :full_text, fn _act -> {:ok, "Testo"} end)
    stub(SummarizerMock, :summarize, fn _act, _text -> {:ok, explanation} end)
    {:ok, _} = GazzettaPerTutti.check_new_acts()
  end

  test "a reader sees the latest acts explained, with a link to the official text", %{conn: conn} do
    published_in_gazzetta(
      [law()],
      explanation("Cambiano le regole per la plastica riciclata usata per il cibo.")
    )

    {:ok, view, _html} = live(conn, ~p"/")

    assert has_element?(view, "#act-26G00217 h2", "Materiali di plastica riciclata")
    assert has_element?(view, "#act-26G00217 .act-summary", "Cambiano le regole per la plastica")

    assert has_element?(
             view,
             ~s(#act-26G00217 a.act-source[href="https://www.gazzettaufficiale.it/eli/id/2026/10/30/26G00217/SG"])
           )
  end

  test "a reader sees what an act is about in plain words, above its official title", %{
    conn: conn
  } do
    published_in_gazzetta(
      [law()],
      explanation("Cambiano le regole.", [], "Più plastica riciclata negli imballaggi del cibo")
    )

    {:ok, view, _html} = live(conn, ~p"/")

    assert has_element?(view, "#act-26G00217 h2", "Più plastica riciclata negli imballaggi")

    assert has_element?(
             view,
             "#act-26G00217 .act-official-title",
             "Materiali di plastica riciclata"
           )
  end

  test "an act the model could not explain points the reader to the official text", %{
    conn: conn
  } do
    GazzettaPerTutti.ActRepository.Postgres.insert_new([%{law() | explain_attempts: 3}])

    {:ok, view, _html} = live(conn, ~p"/")

    assert has_element?(view, "#act-26G00217 .act-summary-unavailable")
    refute has_element?(view, "#act-26G00217 .act-summary-pending")
    assert has_element?(view, "#act-26G00217 a.act-source")
  end

  test "an act explained without a headline keeps its official title as heading", %{conn: conn} do
    published_in_gazzetta([law()], explanation("Cambiano le regole."))

    {:ok, view, _html} = live(conn, ~p"/")

    assert has_element?(view, "#act-26G00217 h2", "Materiali di plastica riciclata")
    refute has_element?(view, "#act-26G00217 .act-official-title")
  end

  test "a reader sees the main changes of an act as a list", %{conn: conn} do
    published_in_gazzetta(
      [law()],
      explanation("Cambiano le regole per la plastica riciclata.", [
        "Le aziende possono usare più plastica riciclata negli imballaggi del cibo.",
        "I controlli sulla plastica riciclata diventano più frequenti."
      ])
    )

    {:ok, view, _html} = live(conn, ~p"/")

    assert has_element?(view, "#act-26G00217 .act-change", "più plastica riciclata")
    assert has_element?(view, "#act-26G00217 .act-change", "controlli")
  end

  test "an act with no changes to list shows only its explanation", %{conn: conn} do
    published_in_gazzetta([law()], explanation("Una nomina.", []))

    {:ok, view, _html} = live(conn, ~p"/")

    assert has_element?(view, "#act-26G00217 .act-summary", "Una nomina.")
    refute has_element?(view, "#act-26G00217 .act-changes")
  end

  test "the most recent acts come first", %{conn: conn} do
    published_in_gazzetta([
      law(code: "26G00210", published_on: ~D[2026-10-28]),
      ministerial_decree(published_on: ~D[2026-10-31])
    ])

    {:ok, view, _html} = live(conn, ~p"/?atti=tutti")

    assert view |> element("#acts li:first-child") |> render() =~ ~s(id="act-26A05686")
    assert has_element?(view, "#act-26A05686 time", "31 ottobre 2026")
  end

  test "a reader sees only laws by default, and can switch to all acts", %{conn: conn} do
    published_in_gazzetta([law(), ministerial_decree()])

    {:ok, view, _html} = live(conn, ~p"/")
    assert has_element?(view, "#filter-laws[aria-current=page]")
    assert has_element?(view, "#act-26G00217")
    refute has_element?(view, "#act-26A05686")

    view |> element("#filter-all") |> render_click()
    assert_patch(view, ~p"/?atti=tutti")
    assert has_element?(view, "#act-26A05686")

    view |> element("#filter-laws") |> render_click()
    assert_patch(view, ~p"/")
    refute has_element?(view, "#act-26A05686")
  end

  test "a reader can follow the acts they are looking at with RSS", %{conn: conn} do
    {:ok, view, _html} = live(conn, ~p"/")
    assert has_element?(view, ~s(#rss-feed[href="/feed.xml"]))

    view |> element("#filter-all") |> render_click()
    assert has_element?(view, ~s(#rss-feed[href="/feed.xml?atti=tutti"]))
  end

  test "a reader can go back to older acts", %{conn: conn} do
    published_in_gazzetta(
      for n <- 1..25 do
        ministerial_decree(code: "26A0#{5600 + n}", published_on: Date.add(~D[2026-10-31], -n))
      end
    )

    {:ok, view, _html} = live(conn, ~p"/?atti=tutti")
    assert has_element?(view, "#act-26A05601")
    refute has_element?(view, "#act-26A05625")

    view |> element("#load-more") |> render_click()

    assert has_element?(view, "#act-26A05625")
    refute has_element?(view, "#load-more")
  end

  test "new acts appear while the page is open, and their explanation follows", %{conn: conn} do
    {:ok, view, _html} = live(conn, ~p"/")
    assert has_element?(view, "#acts-empty")

    stub(GazzettaMock, :recent_acts, fn -> {:ok, [law()]} end)
    stub(GazzettaMock, :full_text, fn _act -> {:ok, "Testo"} end)
    stub(SummarizerMock, :summarize, fn _act, _text -> {:error, :overloaded} end)
    {:ok, _} = GazzettaPerTutti.check_new_acts()

    assert has_element?(view, "#act-26G00217 .act-summary-pending")
    refute has_element?(view, "#acts-empty")

    stub(SummarizerMock, :summarize, fn _act, _text -> {:ok, explanation("Ora è spiegato")} end)
    {:ok, _} = GazzettaPerTutti.check_new_acts()

    assert has_element?(view, "#act-26G00217 .act-summary", "Ora è spiegato")
  end

  test "readers are told that explanations are automatic", %{conn: conn} do
    {:ok, _view, html} = live(conn, ~p"/")

    assert html =~ "Fa fede solo il testo pubblicato nella Gazzetta Ufficiale"
  end

  test "a reader can find out what an act type means, right on the card", %{conn: conn} do
    published_in_gazzetta([law()])

    {:ok, view, _html} = live(conn, ~p"/")

    assert has_element?(view, "#act-26G00217 .act-type button", "Decreto legislativo")

    assert has_element?(
             view,
             "#act-26G00217 .act-type-definition",
             "Ha la stessa forza di una legge"
           )
  end

  test "a reader can find out what a word in the explanation means, right where it is", %{
    conn: conn
  } do
    published_in_gazzetta(
      [law()],
      explanation("Vale dal giorno dopo la pubblicazione in Gazzetta Ufficiale.", [
        "Anche i BTP cambiano, lo dice la Gazzetta Ufficiale."
      ])
    )

    {:ok, view, _html} = live(conn, ~p"/")

    term = "#act-26G00217 .act-summary #term-26G00217-gazzetta-ufficiale"
    assert has_element?(view, "#{term}-button[aria-expanded=false]", "Gazzetta Ufficiale")
    assert has_element?(view, term, "Il giornale ufficiale dello Stato italiano")
    assert has_element?(view, ~s(#{term} a[href="/glossario#gazzetta-ufficiale"]))

    assert has_element?(
             view,
             "#act-26G00217 .act-change #term-26G00217-titoli-di-stato-button",
             "BTP"
           )

    refute has_element?(view, "#act-26G00217 .act-change .glossary-term", "Gazzetta Ufficiale")
  end

  test "the glossary can be reached from the top of every page", %{conn: conn} do
    {:ok, view, _html} = live(conn, ~p"/")

    {:ok, glossary, _html} =
      view |> element("#nav-glossary") |> render_click() |> follow_redirect(conn, ~p"/glossario")

    assert has_element?(glossary, "#nav-glossary")
    assert has_element?(glossary, "#aifa dd", "Agenzia italiana del farmaco")
  end

  test "an unusual act type is shown without a definition", %{conn: conn} do
    published_in_gazzetta([law(heading: "ATTO STRANO 9 ottobre 2026")])

    {:ok, view, _html} = live(conn, ~p"/")

    assert has_element?(view, "#act-26G00217 .act-type-badge", "Atto strano")
    refute has_element?(view, "#act-26G00217 .act-type")
  end

  test "a link to the site shared on social networks shows a preview card", %{conn: conn} do
    page = conn |> get(~p"/") |> html_response(200) |> LazyHTML.from_document()

    meta = fn property ->
      page |> LazyHTML.query(~s(meta[property="#{property}"])) |> LazyHTML.attribute("content")
    end

    assert ["Le nuove norme, spiegate semplici · Gazzetta per tutti"] = meta.("og:title")
    assert [description] = meta.("og:description")
    assert description =~ "Gazzetta Ufficiale"

    assert [image_url] = meta.("og:image")
    assert %URI{scheme: "http" <> _, path: image_path} = URI.parse(image_url)
    assert conn |> recycle() |> get(image_path) |> response(200)
  end

  test "a reader can open the glossary and get back to the acts", %{conn: conn} do
    {:ok, view, _html} = live(conn, ~p"/")

    {:ok, glossary, _html} =
      view |> element("#glossary-link") |> render_click() |> follow_redirect(conn)

    assert has_element?(glossary, "#gazzetta-ufficiale dt", "Gazzetta Ufficiale")
    assert has_element?(glossary, "#decreto-legge dd", "entro 60 giorni")
    assert has_element?(glossary, "#comunicato dd", "Un avviso ufficiale")

    {:ok, _view, _html} =
      glossary |> element("#back-to-acts") |> render_click() |> follow_redirect(conn, ~p"/")
  end
end
