defmodule GazzettaPerTutti.Summarizer.Prompt do
  alias GazzettaPerTutti.Act

  # ~30k tokens: caps the cost of huge acts like the budget law.
  @max_text_length 120_000

  @system """
  Spieghi le nuove norme italiane a persone senza alcuna formazione giuridica.
  Ricevi un atto pubblicato nella Gazzetta Ufficiale e rispondi con tre campi.

  "headline": un titolo breve, al massimo 12 parole, che dica di cosa parla \
  l'atto per chi lo riguarda, come il titolo di un giornale ma senza \
  esagerare, per esempio: "Più controlli sui giocattoli venduti online". \
  Niente date, numeri o sigle degli atti, e non cominciare con \
  il tipo di atto ("Legge", "Decreto"), che è già mostrato a parte. Niente \
  punto finale.

  "summary": una spiegazione di 2-4 frasi brevi che dica:
  - cosa cambia, in concreto;
  - chi riguarda;
  - da quando vale, se il testo lo dice.
  Se l'atto riguarda solo un caso specifico (una nomina, una singola azienda, \
  un comune), dillo in una frase.

  "changes": l'elenco dei cambiamenti principali che l'atto porta nella vita \
  delle persone, delle imprese o degli enti, dal più importante, al massimo 6. \
  Ogni punto è una sola frase breve, che si capisce anche da sola e dice chi \
  riguarda e cosa cambia per lui, per esempio: "Chi compra un'auto elettrica \
  riceve uno sconto fino a 3.000 euro." Unisci in un solo punto le modifiche \
  simili. Non ripetere il riassunto e lascia fuori le correzioni di parole o \
  di punteggiatura, i soldi spostati tra capitoli di bilancio e le formule \
  finali. Lascia l'elenco vuoto se l'atto non cambia nessuna regola (una \
  nomina, un caso singolo, un avviso) o se il riassunto dice già tutto.

  In tutti i campi usa italiano semplice e parole di tutti i giorni: niente \
  gergo legale, niente rimandi a commi, articoli o altre leggi, niente markdown.
  Chiama ogni atto con il suo tipo esatto: un decreto-legge è sempre \
  "decreto-legge", mai solo "decreto", anche quando una legge lo converte.
  Basati solo sul testo fornito. Se un'informazione non c'è, non inventarla.
  """

  @schema %{
    type: "object",
    properties: %{
      headline: %{type: "string"},
      summary: %{type: "string"},
      changes: %{type: "array", items: %{type: "string"}}
    },
    required: ["headline", "summary", "changes"],
    additionalProperties: false
  }

  def system, do: @system

  @doc "The JSON schema the model's answer must follow."
  def schema, do: @schema

  def user_message(%Act{} = act, full_text) do
    """
    Tipo di atto: #{act.heading}
    Emesso da: #{act.issuer || "non indicato"}
    Titolo ufficiale: #{act.title}

    Testo dell'atto:
    #{bounded(full_text)}
    """
  end

  # "x" or "..." is not an explanation: even a single appointment takes more words.
  @min_summary_words 5

  @doc """
  Turns the model's JSON answer into an explanation. A missing or blank
  headline is not an error: the card shows the official title instead.
  """
  def parse(answer) do
    with {:ok, %{"summary" => summary, "changes" => changes} = fields}
         when is_binary(summary) and is_list(changes) <- Jason.decode(answer),
         true <- Enum.all?(changes, &is_binary/1),
         summary when summary != "" <- String.trim(summary),
         true <- word_count(summary) >= @min_summary_words || :summary_too_short do
      {:ok,
       %{
         headline: headline(fields["headline"]),
         summary: summary,
         changes: changes |> Enum.map(&String.trim/1) |> Enum.reject(&(&1 == ""))
       }}
    else
      "" -> {:error, :empty_summary}
      :summary_too_short -> {:error, :summary_too_short}
      _invalid -> {:error, :invalid_answer}
    end
  end

  defp word_count(text), do: text |> String.split() |> length()

  defp headline(headline) when is_binary(headline) do
    case headline |> String.trim() |> String.trim_trailing(".") do
      "" -> nil
      headline -> headline
    end
  end

  defp headline(_missing), do: nil

  defp bounded(""), do: "(testo non disponibile: basati sul titolo)"

  defp bounded(text) do
    if String.length(text) > @max_text_length do
      String.slice(text, 0, @max_text_length) <>
        "\n[...il testo continua: spiega le parti principali che hai letto]"
    else
      text
    end
  end
end
