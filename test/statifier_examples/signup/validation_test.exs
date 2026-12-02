defmodule StatifierExamples.Signup.ValidationTest do
  @moduledoc """
  The stand-in for Riddler's elements package: the two rules a screen's
  questions can declare, and the three things this module deliberately does
  not do.

  A pure test - nothing here names an execution, a chart or LiveView.
  """

  use ExUnit.Case, async: true

  alias Riddler.Finding
  alias StatifierExamples.Signup.{Screens, Validation}

  doctest Validation

  defp question(extra),
    do: Map.merge(%{"type" => "text_question", "key" => "q", "label" => "Q"}, extra)

  describe "required" do
    test "an empty required response is a finding, and a blank one is too" do
      nodes = [question(%{"required" => true})]

      assert Validation.validate(nodes, %{"q" => ""}) == [{"q", "is required"}]
      assert Validation.validate(nodes, %{"q" => "   "}) == [{"q", "is required"}]
      assert Validation.validate(nodes, %{}) == [{"q", "is required"}]
    end

    # Sabotage: made `check/2` test `Map.get(question, "required")` for
    # truthiness instead of `== true`. FIVE cases went red including this one,
    # though not in the way the mutation suggests: a question declaring no
    # `required` key answers `nil`, and `nil and _` raises `BadBooleanError`
    # rather than reading as false, so every case over a question without the
    # key crashed - this one, both email cases, the empty-optional case and
    # the unknown-format raise. Reverted from a copy.
    test "`required` is the document's boolean, not anything truthy" do
      assert Validation.validate([question(%{"required" => "yes"})], %{"q" => ""}) == []
    end

    test "a filled-in required question is nothing at all" do
      assert Validation.validate([question(%{"required" => true})], %{"q" => "Ada"}) == []
    end

    # `Journey.submit/3` validates the form's strings and coerces afterwards,
    # so this case is about the OTHER caller: `validate/2` is public, and a
    # host handing it responses it has already typed must not meet a crash in
    # `blank?/1`.
    test "a numeric response is not blank" do
      assert Validation.validate([question(%{"required" => true})], %{"q" => 5}) == []
    end
  end

  describe "format" do
    # Sabotage: dropped the start/end anchors from `@email`. Exactly this case
    # went red, on the last typo in its list: "ada@example.com is mine" holds an
    # address and an unanchored regex finds it. The three typos before it still
    # failed, which is why the list has that one in it. Reverted from a copy.
    test "email rejects what a reader would call a typo" do
      nodes = [question(%{"format" => "email"})]
      message = "must look like an email address"

      for typo <- ["ada", "ada@", "@example.com", "ada@example", "ada@example.com is mine"] do
        assert Validation.validate(nodes, %{"q" => typo}) == [{"q", message}]
      end
    end

    test "email accepts an ordinary address" do
      assert Validation.validate([question(%{"format" => "email"})], %{"q" => "ada@example.com"}) ==
               []
    end

    # Sabotage: put every format finding as the email message; this test and
    # the Try test on the patron registration fixture went red, then reverted
    # from a copy.
    test "integer and number are put in their own words" do
      integer = [question(%{"format" => "integer"})]
      number = [question(%{"key" => "n", "format" => "number"})]

      for typo <- ["abc", "3.5", "12 years"] do
        assert Validation.validate(integer, %{"q" => typo}) == [{"q", "must be a whole number"}]
      end

      assert Validation.validate(number, %{"n" => "x"}) == [{"n", "must be a number"}]
      assert Validation.validate(integer, %{"q" => "34"}) == []
      assert Validation.validate(number, %{"n" => "3.5"}) == []
    end

    # Sabotage: put any finding other than the two this module words as "is
    # invalid"; this test went red, then reverted from a copy.
    test "a number outside its range keeps riddler's own sentence" do
      nodes = [question(%{"format" => "integer", "min" => 0, "max" => 120})]

      assert [{"q", message}] = Validation.validate(nodes, %{"q" => "121"})
      assert message =~ "at most 120"
    end

    # A format is checked only when there is something to check: an optional
    # question left empty is not a malformed response, and reporting it as one
    # would make every `format` imply `required`.
    test "an empty optional response is not a format failure" do
      assert Validation.validate([question(%{"format" => "email"})], %{"q" => ""}) == []
    end

    # The moduledoc's argument: a document asking for a check nobody runs is
    # a document that silently accepts anything.
    test "a format this module does not implement raises" do
      assert_raise ArgumentError, ~r/no check for format "postcode"/, fn ->
        Validation.validate([question(%{"format" => "postcode"})], %{"q" => "x"})
      end
    end

    # Sabotage: put the phone message as "is invalid"; this test went red,
    # then reverted from a copy.
    test "phone is put in its own words" do
      nodes = [question(%{"format" => "phone"})]
      message = "must be a phone number, with at least seven digits"

      for typo <- ["call me", "555", "12-34"] do
        assert Validation.validate(nodes, %{"q" => typo}) == [{"q", message}]
      end

      assert Validation.validate(nodes, %{"q" => "555-0187"}) == []
    end

    # Sabotage: removed the field "pattern" clause of reader_message/2; the
    # author's defect read as the reader's message and this test went red,
    # then reverted from a copy.
    test "a pattern question declaring no pattern keeps riddler's sentence" do
      nodes = [question(%{"format" => "pattern"})]

      assert [{"q", message}] = Validation.validate(nodes, %{"q" => "x"})
      assert message =~ "declares none"
    end

    # Sabotage: put the pattern message as "is invalid"; this test went red,
    # then reverted from a copy.
    test "pattern is put in its own words" do
      nodes = [question(%{"format" => "pattern", "pattern" => "[0-9]{4}"})]
      message = "must be written in the form this question asks for"

      for typo <- ["12", "12345", "abcd"] do
        assert Validation.validate(nodes, %{"q" => typo}) == [{"q", message}]
      end

      assert Validation.validate(nodes, %{"q" => "1234"}) == []
    end
  end

  describe "what it is given, and what it therefore checks" do
    # The whole reason it takes resolved nodes. `resolve/2` has already
    # dropped what a condition hides, so a required question the reader
    # never saw cannot refuse their submission.
    test "only text_question nodes are checked" do
      nodes = [
        %{"type" => "heading", "key" => "h", "level" => 1, "text" => "Hi", "required" => true},
        %{"type" => "button", "key" => "b", "label" => "Go", "outcome" => "went"}
      ]

      assert Validation.validate(nodes, %{}) == []
    end

    test "one finding per question, in document order" do
      nodes = [
        question(%{"key" => "a", "required" => true}),
        question(%{"key" => "b", "required" => true, "format" => "email"})
      ]

      assert Validation.validate(nodes, %{}) == [{"a", "is required"}, {"b", "is required"}]
    end

    # Two rules about one empty box are one mistake told twice.
    test "a required question with a format reports the emptiness only" do
      nodes = [question(%{"required" => true, "format" => "email"})]

      assert Validation.validate(nodes, %{"q" => ""}) == [{"q", "is required"}]
    end
  end

  describe "against the shipped element document" do
    # The rules this app actually ships, read off the fixture rather than
    # restated: the account screen asks for a name and a work address, and
    # the address carries the `format` se-7wt added to it.
    test "the account screen refuses an empty form and accepts a filled one" do
      nodes = Screens.resolve(Screens.screen("account"), %{})

      assert Validation.validate(nodes, %{}) == [
               {"first_name", "is required"},
               {"email", "is required"}
             ]

      assert Validation.validate(nodes, %{
               "first_name" => "Ada",
               "email" => "ada@example.com"
             }) == []
    end

    test "the account screen refuses a malformed address" do
      nodes = Screens.resolve(Screens.screen("account"), %{})

      assert Validation.validate(nodes, %{"first_name" => "Ada", "email" => "ada"}) ==
               [{"email", "must look like an email address"}]
    end

    # The plan screen's seat count is optional, which is what lets the
    # personal button be reachable without typing anything.
    test "the plan screen demands nothing" do
      nodes = Screens.resolve(Screens.screen("plan"), %{"responses" => %{"seats" => 1}})

      assert Validation.validate(nodes, %{}) == []
    end
  end

  describe "a question's checks" do
    defp dated do
      question(%{
        "format" => "date",
        "checks" => [
          %{
            "code" => "check.not_after_today",
            "condition" => "responses.q::date <= context.today::date",
            "message" => "cannot be after today"
          }
        ]
      })
    end

    # Sabotage: made refusals/3 leave the context out of the root; the
    # future date answered [] and this went red, then reverted from a copy.
    test "are decided against the context they are handed, in the author's words" do
      today = %{"today" => "2026-11-27"}

      assert Validation.validate([dated()], %{"q" => "2026-11-28"}, today) ==
               [{"q", "cannot be after today"}]

      assert [%Finding{code: "check.not_after_today", author_message: "cannot be after today"}] =
               Validation.check([dated()], %{"q" => "2026-11-28"}, today)

      assert Validation.validate([dated()], %{"q" => "2026-11-27"}, today) == []
    end

    test "decide nothing without a context, and raise nothing" do
      assert Validation.validate([dated()], %{"q" => "2999-01-01"}) == []
    end
  end

  describe "a question a group and a row nest" do
    defp nested(inner) do
      [
        %{
          "type" => "group",
          "key" => "g",
          "title" => "Your card",
          "elements" => [%{"type" => "row", "key" => "r", "elements" => inner}]
        }
      ]
    end

    # Sabotage: made formats_by_key/1 read the top-level nodes alone; the
    # nested finding came back in riddler's words and this went red, then
    # reverted from a copy.
    test "is told its format in this app's words" do
      nodes = nested([question(%{"format" => "integer"})])

      assert Validation.validate(nodes, %{"q" => "abc"}) == [{"q", "must be a whole number"}]
    end

    # Sabotage: made refusals/3 look for an unknown format at the top level
    # alone; the nested question raised nothing and this went red, then
    # reverted from a copy.
    test "naming a format with no message raises" do
      nodes = nested([question(%{"format" => "postcode"})])

      assert_raise ArgumentError, ~r/no check for format "postcode"/, fn ->
        Validation.validate(nodes, %{"q" => "RB4 2LT"})
      end
    end

    # Sabotage: made unconditioned/1 drop the condition at the top level
    # alone; riddler answered that the condition could not be decided and
    # this went red, then reverted from a copy.
    test "is checked whatever condition is still on it" do
      nodes = nested([question(%{"required" => true, "condition" => "responses.never == 'set'"})])

      assert Validation.validate(nodes, %{}) == [{"q", "is required"}]
    end
  end
end
