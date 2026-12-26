defmodule GazzettaPerTutti.Summarizer.PromptTest do
  use ExUnit.Case, async: true

  import GazzettaPerTutti.ActsFixtures, only: [law: 0]

  alias GazzettaPerTutti.Summarizer.Prompt

  test "the model is told which act it is explaining, with its text" do
    message = Prompt.user_message(law(), "Art. 1 Il testo della legge")

    assert message =~ "DECRETO LEGISLATIVO 9 ottobre 2026, n. 199"
    assert message =~ law().title
    assert message =~ "Art. 1 Il testo della legge"
  end

  test "a huge act is sent bounded, to keep the cost capped" do
    huge_text = String.duplicate("parola ", 150_000)

    message = Prompt.user_message(law(), huge_text)

    assert String.length(message) < div(String.length(huge_text), 4)
  end

  describe "parse/1" do
    test "reads the explanation and its changes, tidied up" do
      answer =
        ~s({"summary": " Cambia il bollo auto per tutti. ", "changes": [" Si paga meno. ", "", "Si paga online."]})

      assert {:ok,
              %{
                summary: "Cambia il bollo auto per tutti.",
                changes: ["Si paga meno.", "Si paga online."]
              }} =
               Prompt.parse(answer)
    end

    test "reads the plain headline, without a final full stop" do
      answer =
        ~s({"headline": " Più controlli sui giocattoli venduti online. ", "summary": "Nomina il nuovo prefetto di Roma.", "changes": []})

      assert {:ok, %{headline: "Più controlli sui giocattoli venduti online"}} =
               Prompt.parse(answer)
    end

    test "a missing or blank headline leaves the official title in place" do
      assert {:ok, %{headline: nil}} =
               Prompt.parse(~s({"summary": "Nomina il nuovo prefetto di Roma.", "changes": []}))

      assert {:ok, %{headline: nil}} =
               Prompt.parse(
                 ~s({"headline": " ", "summary": "Nomina il nuovo prefetto di Roma.", "changes": []})
               )
    end

    test "an empty list of changes is a valid answer" do
      assert {:ok, %{changes: []}} =
               Prompt.parse(~s({"summary": "Nomina il nuovo prefetto di Roma.", "changes": []}))
    end

    test "an answer without a summary is not used" do
      assert {:error, :empty_summary} = Prompt.parse(~s({"summary": " ", "changes": []}))
    end

    test "a summary too short to explain anything is not used" do
      assert {:error, :summary_too_short} = Prompt.parse(~s({"summary": "x", "changes": []}))
      assert {:error, :summary_too_short} = Prompt.parse(~s({"summary": "...", "changes": []}))

      assert {:ok, _} =
               Prompt.parse(~s({"summary": "Nomina il nuovo prefetto di Roma.", "changes": []}))
    end

    test "an answer that doesn't follow the schema is not used" do
      assert {:error, :invalid_answer} = Prompt.parse("Cambia il bollo auto.")
      assert {:error, :invalid_answer} = Prompt.parse(~s({"summary": "Ok"}))
      assert {:error, :invalid_answer} = Prompt.parse(~s({"summary": "Ok", "changes": [1]}))
    end
  end
end
