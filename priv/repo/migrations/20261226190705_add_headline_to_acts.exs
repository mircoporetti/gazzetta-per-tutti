defmodule GazzettaPerTutti.Repo.Migrations.AddHeadlineToActs do
  use Ecto.Migration

  def change do
    alter table(:acts) do
      add :headline, :text
    end
  end
end
