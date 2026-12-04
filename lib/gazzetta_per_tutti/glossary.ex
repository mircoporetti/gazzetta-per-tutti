defmodule GazzettaPerTutti.Glossary do
  @moduledoc """
  Plain-language definitions of the terms readers meet on act cards.

  Hand-written on purpose: definitions must be exact and stable, unlike the
  AI-generated explanations. For the same reason terms are found in the
  explanations with fixed patterns, not by the language model.
  """

  alias GazzettaPerTutti.Act

  @type term_entry :: %{id: String.t(), term: String.t(), definition: String.t()}

  @typedoc "A piece of text, or a glossary term found in it with its entry."
  @type segment :: String.t() | {String.t(), term_entry()}

  @act_types [
    {"legge",
     "Una regola approvata dal Parlamento, cioè da Camera e Senato. È la forma più classica di norma.",
     ["legg[ei]"]},
    {"legge costituzionale",
     "Una legge che cambia o completa la Costituzione. Il Parlamento deve approvarla due volte, a distanza di almeno tre mesi.",
     ["legg[ei] costituzional[ei]"]},
    {"decreto-legge",
     "Una regola fatta dal Governo quando c'è urgenza. Vale da subito, ma il Parlamento deve confermarla entro 60 giorni, altrimenti decade come se non fosse mai esistita.",
     ["decret[oi][- ]legge"]},
    {"decreto legislativo",
     "Una regola scritta dal Governo su incarico del Parlamento, che prima ha fissato con una legge i temi e i limiti da rispettare. Ha la stessa forza di una legge.",
     ["decreto legislativo", "decreti legislativi"]},
    {"decreto del presidente della repubblica",
     "Un atto firmato dal Presidente della Repubblica, di solito su proposta del Governo. Spesso serve per regolamenti, nomine o per sciogliere i consigli comunali.",
     ["decret[oi] del presidente della repubblica"]},
    {"decreto del presidente del consiglio dei ministri",
     "Un atto firmato dal Presidente del Consiglio (spesso chiamato DPCM). Serve a mettere in pratica leggi già esistenti, per esempio dividendo fondi o organizzando uffici.",
     ["decret[oi] del presidente del consiglio dei ministri", "dpcm"]},
    {"decreto ministeriale",
     "Un atto di un singolo ministero. Mette in pratica una legge nei dettagli: importi, moduli, scadenze, elenchi.",
     ["decret[oi] ministerial[ei]"]},
    {"decreto",
     "Un atto con cui un'autorità pubblica (un ministero, un commissario, un ente) decide qualcosa nel suo campo, applicando leggi già esistenti.",
     ["decret[oi]"]},
    {
      "delibera",
      "Una decisione presa da un organo che vota insieme, come un comitato, un'autorità o un consiglio. Spesso riguarda fondi, tariffe o progetti.",
      ["(?<=la |una |questa |della |nella |alla |dalla |le |delle )delibera|delibere"]
    },
    {
      "determina",
      "Una decisione presa da un ufficio o da un'agenzia pubblica. Per esempio l'Agenzia del farmaco la usa per autorizzare un medicinale o fissarne il prezzo.",
      ["(?<=la |una |questa |della |nella |alla |dalla |le |delle )determin[ae]"]
    },
    {"ordinanza",
     "Un ordine dato da un'autorità per affrontare una situazione precisa, spesso un'emergenza come un terremoto o un'alluvione.",
     ["ordinanz[ae]"]},
    {"provvedimento", "Una decisione di un'autorità pubblica su un caso o un tema specifico.",
     ["provvediment[oi]"]},
    {"regolamento",
     "Un insieme di regole di dettaglio che dice come applicare una legge in pratica.",
     ["regolament[oi]"]},
    {
      "comunicato",
      "Un avviso ufficiale. Di solito non crea regole nuove: informa di qualcosa già deciso, come l'autorizzazione di un farmaco, una nomina o una correzione.",
      ["(?<=il |un |questo |del |nel |dal |al |lo stesso )comunicato"]
    }
  ]

  @general [
    {"gazzetta-ufficiale", "Gazzetta Ufficiale",
     "Il giornale ufficiale dello Stato italiano. Le nuove norme vengono pubblicate qui, e di solito è proprio la pubblicazione a renderle valide.",
     ["gazzetta ufficiale"]},
    {"leggi-e-atti-normativi", "Leggi e atti normativi",
     "Gli atti che creano regole valide per tutti: leggi, decreti-legge, decreti legislativi e alcuni regolamenti. Sono quelli che mostriamo di default.",
     []},
    {"entrata-in-vigore", "Entrata in vigore",
     "Il giorno da cui una norma comincia a valere. Se l'atto non dice altro, di solito è 15 giorni dopo la pubblicazione nella Gazzetta Ufficiale.",
     ["entr\\p{L}* in vigore"]},
    {"commissario", "Commissario",
     "Una persona nominata da un'autorità pubblica per occuparsi di un compito preciso, spesso al posto degli organi normali: gestire un'emergenza o una ricostruzione, guidare un ente in difficoltà, chiudere un'impresa o rappresentare lo Stato in una regione.",
     ["commissari[oa]?"]},
    {"liquidazione-coatta-amministrativa", "Liquidazione coatta amministrativa",
     "La chiusura forzata di un'impresa, di solito perché non riesce più a pagare i debiti, decisa da un'autorità pubblica invece che da un tribunale. Riguarda imprese come cooperative, banche e assicurazioni: un commissario vende i beni e con il ricavato paga i creditori, per quanto possibile.",
     ["liquidazione coatta(?: amministrativa)?"]},
    {"aifa", "AIFA",
     "L'Agenzia italiana del farmaco. È l'ente pubblico che decide quali medicinali si possono vendere in Italia, ne controlla la sicurezza e stabilisce quali paga il Servizio sanitario nazionale.",
     ["aifa", "agenzia italiana del farmaco"]},
    {"farmaco-di-classe-c", "Farmaco di classe C",
     "Un medicinale che il Servizio sanitario nazionale non rimborsa: chi lo usa lo paga per intero. La sigla C(nn) indica i farmaci nuovi non ancora valutati per il rimborso, che nel frattempo sono a carico di chi li compra.",
     ["classe c(?: ?\\(nn\\))?"]},
    {"titoli-di-stato", "Titoli di Stato",
     "Prestiti che cittadini, banche e investitori fanno allo Stato comprando titoli come BTP e CCT. Lo Stato li ripaga alla scadenza e nel frattempo versa degli interessi.",
     ["titol[oi] di stato", "btp", "cct(?:eu)?", "buon[oi] del tesoro(?: poliennal[ei])?"]}
  ]

  @definitions Map.new(@act_types, fn {term, definition, _forms} -> {term, definition} end)

  @doc "The definition of an act's type, or nil when the type is not in the glossary."
  @spec act_type(Act.t()) :: String.t() | nil
  def act_type(%Act{type: type}) when is_binary(type), do: @definitions[String.downcase(type)]
  def act_type(%Act{}), do: nil

  @doc "Every term, for the glossary page: general terms first, then act types."
  @spec entries() :: [term_entry()]
  def entries, do: Enum.map(entries_with_forms(), &Map.delete(&1, :forms))

  @doc "The anchor of an act type on the glossary page."
  @spec act_type_anchor(Act.t()) :: String.t()
  def act_type_anchor(%Act{type: type}), do: slug(type)

  @doc """
  Splits the texts of an act's card into plain text and the glossary terms
  found in them, so they can be explained where they appear.

  Only the first occurrence of a term across all the texts is marked, and the
  terms the act's own type starts with are left out, since its badge already
  explains them: on a "Decreto ministeriale" card, neither "decreto ministeriale"
  nor "decreto".
  """
  @spec annotate([String.t()], Act.t()) :: [[segment()]]
  def annotate(texts, %Act{type: type}) do
    own_type = String.downcase(type || "")

    {matchable, regex} =
      entries_with_forms()
      |> Enum.reject(&String.starts_with?(own_type, String.downcase(&1.term)))
      |> matcher()

    {segments, _seen} = Enum.map_reduce(texts, MapSet.new(), &segment(&1, &2, matchable, regex))
    segments
  end

  defp entries_with_forms do
    general =
      for {id, term, definition, forms} <- @general,
          do: %{id: id, term: term, definition: definition, forms: forms}

    act_types =
      for {term, definition, forms} <- @act_types,
          do: %{
            id: slug(term),
            term: String.capitalize(term),
            definition: definition,
            forms: forms
          }

    general ++ act_types
  end

  defp matcher(entries) do
    forms =
      for entry <- entries, form <- entry.forms do
        {entry, form}
      end
      |> Enum.sort_by(fn {_entry, form} -> -String.length(form) end)

    source =
      Enum.map_join(forms, "|", fn {_entry, form} ->
        "((?<![\\p{L}\\d])(?:#{form})(?![\\p{L}\\d]))"
      end)

    {Enum.map(forms, fn {entry, _form} -> Map.delete(entry, :forms) end),
     Regex.compile!(source, "iu")}
  end

  defp segment(text, seen, entries, regex) do
    matches = Regex.scan(regex, text, return: :index)

    {segments, seen, rest_at} =
      Enum.reduce(matches, {[], seen, 0}, fn [{at, length} | groups], {segments, seen, from} ->
        entry = groups |> Enum.find_index(&(elem(&1, 0) >= 0)) |> then(&Enum.at(entries, &1))

        if MapSet.member?(seen, entry.id) do
          {segments, seen, from}
        else
          before = binary_part(text, from, at - from)
          found = binary_part(text, at, length)
          {[{found, entry}, before | segments], MapSet.put(seen, entry.id), at + length}
        end
      end)

    rest = binary_part(text, rest_at, byte_size(text) - rest_at)

    {[rest | segments] |> Enum.reverse() |> Enum.reject(&(&1 == "")), seen}
  end

  defp slug(term), do: term |> String.downcase() |> String.replace(~r/[^a-z]+/, "-")
end
