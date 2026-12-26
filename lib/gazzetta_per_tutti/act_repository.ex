defmodule GazzettaPerTutti.ActRepository do
  @moduledoc false

  alias GazzettaPerTutti.Act

  @doc "Stores only the acts not stored yet, atomically, and returns them."
  @callback insert_new([Act.t()]) :: [Act.t()]

  @callback save_summary(Act.t()) :: Act.t()

  @doc """
  Acts not explained yet, or explained before their list of changes existed,
  that got fewer than `max_attempts` unusable answers from the model.
  """
  @callback list_unsummarized(limit :: pos_integer(), max_attempts :: pos_integer()) :: [Act.t()]

  @doc "Counts one more unusable answer from the model for the act."
  @callback count_failed_explanation(Act.t()) :: :ok

  @doc "Options: `:limit`, `:offset`, `:only_laws`, `:only_explained`."
  @callback list(keyword()) :: [Act.t()]
end
