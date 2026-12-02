defmodule StatifierExamplesWeb.LibraryKinds do
  @moduledoc """
  The function components that draw the library's own element kinds, and
  the component map `RiddlerLiveView.Journey` takes for them
  (`components/0`).

  The library names one kind, the branch picker, in its one type set,
  `library.kinds/1` (`StatifierExamples.Library.Kinds`). The Journey page
  hands `RiddlerLiveView.Journey` this map in its `components` assign and
  the set in its `sets` assign, so the component names `library.kinds/1`
  to the host and draws the branch picker riddler hands it.

  ## The branch picker

  `branch_picker/1` draws the element as a `<fieldset>` opening on its
  `label`, with one radio input per branch, named by the element's `key`,
  so the branch a patron picks is the form's value under that key, which
  the component hands the host in the submit's responses. A branch that
  does not carry a string `value` and `label` is not drawn. A re-present
  hands the element the raw form value under its key as its `"value"`,
  and the branch it names is drawn picked, so a patron loses no pick when
  the screen is drawn again.

  The markup carries `data-riddler-element` and `data-riddler-key`, as the
  markup of every element `RiddlerLiveView.Components` draws does, and
  every `id` it derives opens on the `id_prefix` it is handed. A finding
  that names the element is drawn under it, in its `author_message` where
  it carries one; riddler raises none for the kind, and this app's host
  none either.
  """

  use Phoenix.Component

  @doc """
  The component map for the library's kinds: each kind's type name to the
  function component that draws it.
  """
  @spec components() :: %{String.t() => (map() -> Phoenix.LiveView.Rendered.t())}
  def components, do: %{"branch_picker" => &branch_picker/1}

  @doc "Draws a branch picker (the moduledoc's \"The branch picker\")."
  attr :element, :map, required: true
  attr :id_prefix, :string, default: nil
  attr :findings, :list, default: []
  attr :moves, :map, default: %{}
  attr :finding_text, :any, default: nil
  attr :blocked_by, :any, default: nil

  @spec branch_picker(map()) :: Phoenix.LiveView.Rendered.t()
  def branch_picker(assigns) do
    key = assigns.element["key"]
    base = Enum.join(Enum.reject([assigns.id_prefix, "element", key], &is_nil/1), "-")

    assigns =
      assign(assigns,
        key: key,
        base: base,
        branches: branches(assigns.element["branches"]),
        picked: assigns.element["value"],
        drawn_findings: findings_of(assigns.findings, key)
      )

    ~H"""
    <fieldset
      class="library-branch-picker"
      data-riddler-element="branch_picker"
      data-riddler-key={@key}
      aria-labelledby={"#{@base}-legend"}
    >
      <legend id={"#{@base}-legend"}>{@element["label"]}</legend>
      <div :for={branch <- @branches} data-branch={branch["value"]}>
        <input
          type="radio"
          id={"#{@base}-branch-#{branch["value"]}"}
          name={@key}
          value={branch["value"]}
          checked={branch["value"] == @picked}
          required
        />
        <label for={"#{@base}-branch-#{branch["value"]}"}>{branch["label"]}</label>
      </div>
      <p :for={finding <- @drawn_findings} role="alert">{finding}</p>
    </fieldset>
    """
  end

  # The branches that carry a string `value` and `label`, in document order.
  @spec branches(term()) :: [map()]
  defp branches(branches) when is_list(branches) do
    Enum.filter(branches, fn
      %{"value" => value, "label" => label} -> is_binary(value) and is_binary(label)
      _other -> false
    end)
  end

  defp branches(_none), do: []

  # The text of every finding that names the element `key`.
  @spec findings_of(term(), String.t()) :: [String.t()]
  defp findings_of(findings, key) do
    findings
    |> List.wrap()
    |> Enum.filter(&(field(&1, :element_key) == key))
    |> Enum.map(&(field(&1, :author_message) || field(&1, :message)))
    |> Enum.filter(&is_binary/1)
  end

  defp field(%{} = finding, name),
    do: Map.get(finding, name) || Map.get(finding, Atom.to_string(name))

  defp field(_finding, _name), do: nil
end
