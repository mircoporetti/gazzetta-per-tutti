defmodule GazzettaPerTutti.ActRepository.ActRecord do
  @moduledoc false
  use Ecto.Schema

  @primary_key {:code, :string, autogenerate: false}
  schema "acts" do
    field :heading, :string
    field :issuer, :string
    field :type, :string
    field :title, :string
    field :url, :string
    field :law, :boolean, default: false
    field :published_on, :date
    field :headline, :string
    field :summary, :string
    field :changes, {:array, :string}
    field :summarized_at, :utc_datetime
    field :explain_attempts, :integer, default: 0

    timestamps(type: :utc_datetime)
  end
end
