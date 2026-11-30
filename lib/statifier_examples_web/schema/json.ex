defmodule StatifierExamplesWeb.Schema.JSON do
  @moduledoc """
  `StatifierExamplesWeb.Schema`'s own `JSON` scalar: a JSON value carried
  as it is, read back in the shape it is written out.

  `serialize` hands the value on unchanged, so a field of this type goes
  out as an object, a list, a string, a number, a boolean or null. `parse`
  takes the same values in, as a literal or a variable, so a client can
  send back what it read:

    * a string, a number, a boolean or null is that value;
    * an object is checked here, and Absinthe builds its value from its
      fields, keys as the client wrote them (the scalar is `open_ended` so
      that an object reaches `parse` at all);
    * a list is taken inside an object. At the top of an argument Absinthe
      refuses a list for a scalar before `parse` is asked.

  Anything JSON cannot write, an enum literal anywhere in an object among
  them, is refused.
  """

  use Absinthe.Schema.Notation

  alias Absinthe.Blueprint.Input

  @desc "A JSON value, carried as it is: this app's own scalar."
  scalar :json, name: "JSON", open_ended: true do
    serialize &Function.identity/1
    parse &__MODULE__.parse/1
  end

  @leaves [Input.Null, Input.String, Input.Integer, Input.Float, Input.Boolean]

  @doc """
  Reads an input as the JSON value it writes, or `:error` for one JSON
  cannot write. Public only because the scalar's `parse` takes a remote
  capture.
  """
  @spec parse(term()) :: {:ok, term()} | :error
  def parse(%Input.Null{}), do: {:ok, nil}
  def parse(%struct{value: value}) when struct in @leaves, do: {:ok, value}
  def parse(%Input.Object{} = object), do: if(json?(object), do: {:ok, object}, else: :error)
  def parse(_not_json), do: :error

  @spec json?(term()) :: boolean()
  defp json?(%Input.Object{fields: fields}),
    do: Enum.all?(fields, fn %Input.Field{input_value: input} -> json?(input) end)

  defp json?(%Input.List{items: items}), do: Enum.all?(items, &json?/1)
  defp json?(%Input.Value{normalized: normalized}), do: json?(normalized)
  defp json?(%struct{}) when struct in @leaves, do: true
  defp json?(_not_json), do: false
end
