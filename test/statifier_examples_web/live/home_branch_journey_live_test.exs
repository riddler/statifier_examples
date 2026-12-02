defmodule StatifierExamplesWeb.HomeBranchJourneyLiveTest do
  @moduledoc """
  `/signup-journey?path=patron_home_branch`: the patron home branch Path
  (`StatifierExamples.Library.HomeBranch`) on the Journey page. The page
  hands `RiddlerLiveView.Journey` the library's component map and its
  type set, so the name screen is drawn as the group and the row the
  document writes, and the branch screen's branch picker is drawn by the
  library's own component (`StatifierExamplesWeb.LibraryKinds`).
  """

  use StatifierExamplesWeb.ConnCase, async: false

  import Phoenix.LiveViewTest

  @path "/signup-journey?path=patron_home_branch"

  defp key(key), do: ~s([data-riddler-key="#{key}"])

  defp press(live, key, values) do
    live
    |> form("#journey form", values)
    |> put_submitter("button" <> key(key))
    |> render_submit()

    render(live)
  end

  defp started(conn) do
    {:ok, live, _html} = live(init_test_session(conn, visitor: "P-2001"), @path)
    refute has_element?(live, "#journey-error")
    live |> element("#start-journey") |> render_click()
    live
  end

  defp on_branch_screen(conn) do
    live = started(conn)
    press(live, "patron_continue", %{"first_name" => "Rosa", "family_name" => "Okafor"})
    live
  end

  # Sabotage (run): took the `sets` assign off the page's Journey component;
  # the component did not name `library.kinds/1`, the branch screen was
  # drawn as the `unsupported_elements` waiting answer and this went red.
  # Restored from a copy. Then made `JourneyHost.page_opts/1` answer the
  # options with no names; the page read its own view as that waiting
  # answer, drew its waiting line and this went red. Restored from a copy.
  test "the branch picker is drawn through the component map, beside no waiting line", %{
    conn: conn
  } do
    live = on_branch_screen(conn)

    picker = ~s(fieldset[data-riddler-element="branch_picker"]) <> key("home_branch")

    assert has_element?(live, picker)
    assert has_element?(live, picker <> " legend", "Which branch will you collect holds from?")
    assert has_element?(live, ~s(input[type="radio"][name="home_branch"][value="central"]))
    assert has_element?(live, ~s(input[type="radio"][name="home_branch"][value="eastside"]))
    refute has_element?(live, ~s([data-riddler-reason="unsupported_elements"]))
    refute has_element?(live, "#journey-waiting")
  end

  test "the name screen is drawn as the group and the row the document writes", %{conn: conn} do
    live = started(conn)

    assert has_element?(
             live,
             ~s(fieldset[data-riddler-element="group"]) <> key("patron_name_group")
           )

    assert has_element?(live, ~s([data-riddler-element="row"]) <> key("patron_name_row"))

    assert has_element?(
             live,
             key("patron_name_row") <> " " <> ~s(input[name="first_name"])
           )
  end

  test "a pick survives a re-present, and the press records it", %{conn: conn} do
    live = on_branch_screen(conn)

    live |> form("#journey form", %{"home_branch" => "eastside"}) |> render_change()

    assert has_element?(live, ~s(input[name="home_branch"][value="eastside"][checked]))

    press(live, "home_branch_register", %{"home_branch" => "eastside"})

    assert has_element?(live, "#journey-finished", "The execution finished: done.")
    assert render(live) =~ "&quot;home_branch&quot; =&gt; &quot;eastside&quot;"
  end
end
