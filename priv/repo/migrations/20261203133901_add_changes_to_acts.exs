defmodule GazzettaPerTutti.Repo.Migrations.AddChangesToActs do
  use Ecto.Migration

  def change do
    alter table(:acts) do
      add :changes, {:array, :text}
    end

    drop index(:acts, [:published_on],
           where: "summary IS NULL",
           name: :acts_waiting_for_summary_index
         )

    create index(:acts, [:published_on],
             where: "changes IS NULL",
             name: :acts_waiting_for_explanation_index
           )
  end
end
