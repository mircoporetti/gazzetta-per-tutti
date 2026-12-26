defmodule GazzettaPerTuttiTest do
  use GazzettaPerTutti.DataCase, async: true

  import Mox
  import GazzettaPerTutti.ActsFixtures

  alias GazzettaPerTutti.ActRepository.Postgres
  alias GazzettaPerTutti.GazzettaMock
  alias GazzettaPerTutti.SummarizerMock

  setup :verify_on_exit!

  defp published_in_gazzetta(acts), do: stub(GazzettaMock, :recent_acts, fn -> {:ok, acts} end)

  defp full_text_available,
    do: stub(GazzettaMock, :full_text, fn act -> {:ok, "Testo di #{act.code}"} end)

  defp explained_as(fun), do: stub(SummarizerMock, :summarize, fun)

  describe "check_new_acts/0" do
    test "new acts in the Gazzetta are stored with their plain explanation" do
      published_in_gazzetta([law()])
      full_text_available()

      explained_as(fn act, "Testo di 26G00217" ->
        assert act.code == "26G00217"

        {:ok,
         explanation(
           "Cambiano le regole per la plastica riciclata usata per il cibo.",
           ["Le aziende possono usare più plastica riciclata negli imballaggi del cibo."],
           "Più plastica riciclata negli imballaggi del cibo"
         )}
      end)

      assert {:ok, %{new: 1, explained: 1}} = GazzettaPerTutti.check_new_acts()

      assert [act] = GazzettaPerTutti.list_acts()
      assert act.headline == "Più plastica riciclata negli imballaggi del cibo"
      assert act.summary == "Cambiano le regole per la plastica riciclata usata per il cibo."

      assert act.changes == [
               "Le aziende possono usare più plastica riciclata negli imballaggi del cibo."
             ]

      assert act.url == "https://www.gazzettaufficiale.it/eli/id/2026/10/30/26G00217/SG"
      assert act.type == "Decreto legislativo"
      assert act.law
    end

    test "an act already explained is never explained again" do
      published_in_gazzetta([law()])
      full_text_available()

      expect(SummarizerMock, :summarize, 1, fn _act, _text ->
        {:ok, explanation("Spiegazione")}
      end)

      {:ok, _} = GazzettaPerTutti.check_new_acts()

      assert {:ok, %{new: 0, explained: 0}} = GazzettaPerTutti.check_new_acts()
      assert [_only_one] = GazzettaPerTutti.list_acts()
    end

    test "an act that could not be explained is retried at the next check" do
      published_in_gazzetta([law()])
      full_text_available()

      expect(SummarizerMock, :summarize, fn _act, _text -> {:error, :overloaded} end)
      assert {:ok, %{new: 1, explained: 0}} = GazzettaPerTutti.check_new_acts()
      assert [%{summary: nil}] = GazzettaPerTutti.list_acts()

      expect(SummarizerMock, :summarize, fn _act, _text -> {:ok, explanation("Spiegazione")} end)
      assert {:ok, %{new: 0, explained: 1}} = GazzettaPerTutti.check_new_acts()
      assert [%{summary: "Spiegazione"}] = GazzettaPerTutti.list_acts()
    end

    test "an act the model keeps answering badly is tried a few times, then left alone" do
      published_in_gazzetta([law()])
      full_text_available()

      expect(SummarizerMock, :summarize, 3, fn _act, _text -> {:error, :summary_too_short} end)

      for _check <- 1..5, do: {:ok, %{explained: 0}} = GazzettaPerTutti.check_new_acts()

      assert [%{summary: nil, explain_attempts: 3} = act] = GazzettaPerTutti.list_acts()
      assert GazzettaPerTutti.Act.explanation_given_up?(act)
    end

    test "an act is retried for as long as the model is unreachable" do
      published_in_gazzetta([law()])
      full_text_available()

      expect(SummarizerMock, :summarize, 5, fn _act, _text -> {:error, :overloaded} end)
      for _check <- 1..5, do: {:ok, %{explained: 0}} = GazzettaPerTutti.check_new_acts()

      expect(SummarizerMock, :summarize, fn _act, _text -> {:ok, explanation("Spiegazione")} end)
      assert {:ok, %{explained: 1}} = GazzettaPerTutti.check_new_acts()
      assert [%{summary: "Spiegazione", explain_attempts: 0}] = GazzettaPerTutti.list_acts()
    end

    test "an act explained before the list of changes existed is explained again" do
      Postgres.insert_new([%{law() | summary: "Vecchia spiegazione"}])
      published_in_gazzetta([])
      full_text_available()

      explained_as(fn _act, _text ->
        {:ok, explanation("Nuova spiegazione", ["Cambia una regola"])}
      end)

      assert [%{summary: "Vecchia spiegazione", changes: nil}] = GazzettaPerTutti.list_acts()
      assert {:ok, %{new: 0, explained: 1}} = GazzettaPerTutti.check_new_acts()

      assert [%{summary: "Nuova spiegazione", changes: ["Cambia una regola"]}] =
               GazzettaPerTutti.list_acts()
    end

    test "an act with no changes to list is not explained again" do
      published_in_gazzetta([law()])
      full_text_available()

      expect(SummarizerMock, :summarize, 1, fn _act, _text -> {:ok, explanation("Una nomina")} end)

      {:ok, _} = GazzettaPerTutti.check_new_acts()

      assert {:ok, %{new: 0, explained: 0}} = GazzettaPerTutti.check_new_acts()
      assert [%{changes: []}] = GazzettaPerTutti.list_acts()
    end

    test "when the full text can't be read the act is not explained, and stays listed" do
      published_in_gazzetta([law()])
      stub(GazzettaMock, :full_text, fn _act -> {:error, {:http_status, 503}} end)

      assert {:ok, %{new: 1, explained: 0}} = GazzettaPerTutti.check_new_acts()
      assert [%{code: "26G00217", summary: nil}] = GazzettaPerTutti.list_acts()
    end

    test "when the Gazzetta is unreachable nothing changes" do
      stub(GazzettaMock, :recent_acts, fn -> {:error, :timeout} end)

      assert {:error, :timeout} = GazzettaPerTutti.check_new_acts()
      assert GazzettaPerTutti.list_acts() == []
    end

    test "subscribers hear about new acts and then about their explanation" do
      GazzettaPerTutti.subscribe()
      published_in_gazzetta([law()])
      full_text_available()
      explained_as(fn _act, _text -> {:ok, explanation("Spiegazione")} end)

      {:ok, _} = GazzettaPerTutti.check_new_acts()

      assert_receive {:act_published, %{code: "26G00217", summary: nil}}
      assert_receive {:act_explained, %{code: "26G00217", summary: "Spiegazione"}}
    end
  end

  describe "import_issues/2" do
    test "stores the acts of past issues, to be explained by the next check" do
      GazzettaPerTutti.subscribe()

      stub(GazzettaMock, :acts_published_between, fn ~D[2026-10-01], ~D[2026-10-31] ->
        {:ok, [law(), ministerial_decree()]}
      end)

      assert {:ok, %{new: 2}} = GazzettaPerTutti.import_issues(~D[2026-10-01], ~D[2026-10-31])
      assert [%{summary: nil}, %{summary: nil}] = GazzettaPerTutti.list_acts()
      refute_received {:act_published, _act}

      published_in_gazzetta([])
      full_text_available()
      explained_as(fn _act, _text -> {:ok, explanation("Spiegazione")} end)

      assert {:ok, %{new: 0, explained: 2}} = GazzettaPerTutti.check_new_acts()
    end

    test "skips the acts already stored" do
      published_in_gazzetta([law()])
      full_text_available()
      explained_as(fn _act, _text -> {:ok, explanation("Spiegazione")} end)
      {:ok, _} = GazzettaPerTutti.check_new_acts()

      stub(GazzettaMock, :acts_published_between, fn _from, _to ->
        {:ok, [law(), ministerial_decree()]}
      end)

      assert {:ok, %{new: 1}} = GazzettaPerTutti.import_issues(~D[2026-10-01], ~D[2026-10-31])

      assert [%{code: "26A05686", summary: nil}, %{code: "26G00217", summary: "Spiegazione"}] =
               GazzettaPerTutti.list_acts()
    end

    test "when the Gazzetta is unreachable nothing is stored" do
      stub(GazzettaMock, :acts_published_between, fn _from, _to -> {:error, :timeout} end)

      assert {:error, :timeout} = GazzettaPerTutti.import_issues(~D[2026-10-01], ~D[2026-10-31])
      assert GazzettaPerTutti.list_acts() == []
    end
  end

  describe "list_acts/1" do
    setup do
      published_in_gazzetta([
        law(code: "26G00210", published_on: ~D[2026-10-28]),
        ministerial_decree(code: "26A05686", published_on: ~D[2026-10-31]),
        law(code: "26G00217", published_on: ~D[2026-10-30])
      ])

      full_text_available()
      explained_as(fn _act, _text -> {:ok, explanation("Spiegazione")} end)
      {:ok, _} = GazzettaPerTutti.check_new_acts()
      :ok
    end

    test "shows the most recent acts first" do
      assert ["26A05686", "26G00217", "26G00210"] = codes(GazzettaPerTutti.list_acts())
    end

    test "can show only laws, leaving out ministerial decrees and notices" do
      assert ["26G00217", "26G00210"] = codes(GazzettaPerTutti.list_acts(only_laws: true))
    end

    test "is paginated" do
      assert ["26G00217"] = codes(GazzettaPerTutti.list_acts(limit: 1, offset: 1))
    end

    test "can show only the acts already explained" do
      Postgres.insert_new([law(code: "26G00230", published_on: ~D[2026-11-02])])

      assert "26G00230" in codes(GazzettaPerTutti.list_acts())

      assert ["26A05686", "26G00217", "26G00210"] =
               codes(GazzettaPerTutti.list_acts(only_explained: true))
    end
  end

  defp codes(acts), do: Enum.map(acts, & &1.code)
end
