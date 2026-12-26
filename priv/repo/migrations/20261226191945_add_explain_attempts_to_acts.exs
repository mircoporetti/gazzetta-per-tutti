defmodule GazzettaPerTutti.Repo.Migrations.AddExplainAttemptsToActs do
  use Ecto.Migration

  def change do
    alter table(:acts) do
      # Unusable answers from the model, so an act it can't explain is not retried forever.
      add :explain_attempts, :integer, null: false, default: 0
    end
  end
end
