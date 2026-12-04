defmodule GazzettaPerTutti.GlossaryTest do
  use ExUnit.Case, async: true

  import GazzettaPerTutti.ActsFixtures, only: [law: 0, law: 1, ministerial_decree: 0]

  alias GazzettaPerTutti.Glossary

  defp annotated(texts, act) do
    texts
    |> Glossary.annotate(act)
    |> Enum.map(fn segments ->
      Enum.map_join(segments, fn
        {text, entry} -> "[#{text}→#{entry.id}]"
        text -> text
      end)
    end)
  end

  describe "annotate/2" do
    test "marks the glossary terms found in the texts of a card" do
      assert annotated(
               ["Vale dopo la pubblicazione in Gazzetta Ufficiale, lo dice l'AIFA."],
               law()
             ) == [
               "Vale dopo la pubblicazione in [Gazzetta Ufficiale→gazzetta-ufficiale], lo dice l'[AIFA→aifa]."
             ]
    end

    test "marks a term only the first time it appears on the card" do
      assert annotated(
               ["Lo pubblica la Gazzetta Ufficiale.", "Anche la gazzetta ufficiale."],
               law()
             ) == [
               "Lo pubblica la [Gazzetta Ufficiale→gazzetta-ufficiale].",
               "Anche la gazzetta ufficiale."
             ]
    end

    test "finds the common forms of a term" do
      assert annotated(["Le regole entreranno in vigore a marzo."], law()) ==
               ["Le regole [entreranno in vigore→entrata-in-vigore] a marzo."]

      assert annotated(["Il farmaco è in classe C(nn), come i BTP."], law()) ==
               [
                 "Il farmaco è in [classe C(nn)→farmaco-di-classe-c], come i [BTP→titoli-di-stato]."
               ]
    end

    test "prefers the most specific term" do
      assert annotated(["Converte un decreto-legge."], law()) ==
               ["Converte un [decreto-legge→decreto-legge]."]

      assert annotated(["Va in liquidazione coatta amministrativa."], law()) ==
               ["Va in [liquidazione coatta amministrativa→liquidazione-coatta-amministrativa]."]
    end

    test "leaves out the terms the card's own type already explains" do
      assert annotated(
               ["Il decreto fissa i prezzi del decreto ministeriale."],
               ministerial_decree()
             ) ==
               ["Il decreto fissa i prezzi del decreto ministeriale."]

      assert annotated(
               ["Il decreto converte la legge."],
               law(heading: "DECRETO-LEGGE 1 ottobre 2026")
             ) ==
               ["Il decreto converte la [legge→legge]."]
    end

    test "doesn't take verbs for act types" do
      assert annotated(["Il prezzo determina il costo, come ha comunicato l'ente."], law()) ==
               ["Il prezzo determina il costo, come ha comunicato l'ente."]

      assert annotated(["Lo dice la determina e il comunicato."], law()) ==
               ["Lo dice la [determina→determina] e il [comunicato→comunicato]."]
    end

    test "matches whole words only" do
      assert annotated(["Un aumento leggero per i commissariati."], law()) ==
               ["Un aumento leggero per i commissariati."]
    end
  end

  test "the glossary page lists the new terms, without their matching forms" do
    ids = Enum.map(Glossary.entries(), & &1.id)

    assert "commissario" in ids
    assert "liquidazione-coatta-amministrativa" in ids
    assert "aifa" in ids
    assert "farmaco-di-classe-c" in ids
    assert "titoli-di-stato" in ids
    refute Enum.any?(Glossary.entries(), &Map.has_key?(&1, :forms))
  end
end
