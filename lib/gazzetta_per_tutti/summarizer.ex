defmodule GazzettaPerTutti.Summarizer do
  @moduledoc false

  alias GazzettaPerTutti.Act

  @typedoc "`changes` is empty when the act changes no rules, or the summary already says it all."
  @type explanation :: %{summary: String.t(), changes: [String.t()]}

  @callback summarize(Act.t(), full_text :: String.t()) :: {:ok, explanation()} | {:error, term()}
end
