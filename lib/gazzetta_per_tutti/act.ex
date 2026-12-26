defmodule GazzettaPerTutti.Act do
  @enforce_keys [:code, :heading, :title, :url, :published_on]
  defstruct [
    :code,
    :heading,
    :issuer,
    :type,
    :title,
    :url,
    :published_on,
    :headline,
    :summary,
    :changes,
    :summarized_at,
    law: false,
    explain_attempts: 0
  ]

  @type t :: %__MODULE__{
          code: String.t(),
          heading: String.t(),
          issuer: String.t() | nil,
          type: String.t(),
          title: String.t(),
          url: String.t(),
          published_on: Date.t(),
          headline: String.t() | nil,
          summary: String.t() | nil,
          changes: [String.t()] | nil,
          summarized_at: DateTime.t() | nil,
          law: boolean(),
          explain_attempts: non_neg_integer()
        }

  # In the "codice redazionale", G marks primary legislation and A everything else.
  @law_code ~r/^\d{2}G\d+$/
  # "DECRETO LEGISLATIVO 9 ottobre 2026, n. 199" -> "DECRETO LEGISLATIVO"
  @type_in_heading ~r/^(.+?)\s+\d{1,2}°?\s+\p{L}+\s+\d{4}/u

  def new(attrs) do
    act = struct!(__MODULE__, attrs)
    %{act | type: type_from(act), law: Regex.match?(@law_code, act.code)}
  end

  @doc "How many unusable answers from the model an act gets before it's no longer retried."
  def max_explain_attempts, do: 3

  @doc "True when the model kept giving unusable answers and the act is no longer retried."
  def explanation_given_up?(%__MODULE__{changes: nil, explain_attempts: attempts}),
    do: attempts >= max_explain_attempts()

  def explanation_given_up?(%__MODULE__{}), do: false

  def summarize(%__MODULE__{} = act, explanation, at \\ DateTime.utc_now(:second)) do
    %{
      act
      | headline: Map.get(explanation, :headline),
        summary: explanation.summary,
        changes: explanation.changes,
        summarized_at: at
    }
  end

  defp type_from(%__MODULE__{heading: heading, issuer: issuer}) do
    type =
      case Regex.run(@type_in_heading, heading) do
        [_, type] -> String.capitalize(type)
        nil -> String.capitalize(heading)
      end

    if type == "Decreto" and ministry?(issuer), do: "Decreto ministeriale", else: type
  end

  defp ministry?(issuer), do: is_binary(issuer) and String.starts_with?(issuer, "MINISTERO")
end
