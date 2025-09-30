defmodule ErrorApi.QueryBuilder do
  import Ecto.Query, only: [limit: 2, offset: 2, where: 3, select: 3, exclude: 2, order_by: 2]

  alias ErrorApi.Repo

  def get_total_query(_query, %{"is_include_total" => "false"}), do: nil

  def get_total_query(query, _) do
    query
    |> exclude(:limit)
    |> exclude(:offset)
    |> exclude(:order_by)
    |> select([_], count())
    |> Repo.one()
  end

  def handle_page_pagination(query, %{"pageSize" => pageSize, "pageNum" => pageNum} = args) do
    limit = String.to_integer(pageSize)
    offset = String.to_integer(pageNum)

    offset =
      if offset > 0 do
        offset
      else
        1
      end

    args =
      args
      |> Map.put("limit", limit)
      |> Map.delete("pageSize")
      |> Map.put("offset", limit * (offset - 1))
      |> Map.delete("pageNum")

    query |> apply_limit(args) |> apply_offset(args)
  end

  def handle_page_pagination(query, %{"limit" => limit, "offset" => offset} = args) do
    args =
      args
      |> Map.put("limit", String.to_integer(limit))
      |> Map.put("offset", String.to_integer(offset))

    query |> apply_limit(args) |> apply_offset(args)
  end

  def handle_page_pagination(query, %{"limit" => limit, "cursor_id" => _} = args) do
    args =
      args
      |> Map.put("limit", String.to_integer(limit))

    query |> apply_limit(args) |> apply_cursor_paginate(args)
  end

  def handle_page_pagination(query, %{"limit" => limit} = args),
    do:
      query
      |> apply_limit(
        args
        |> Map.put("limit", String.to_integer(limit))
      )

  def handle_page_pagination(query, args), do: query |> apply_limit(args)

  def query_params_to_query(args, schema) do
    args
    |> Map.to_list()
    |> build_filter_params()
    |> apply_filter(schema)
  end

  def apply_cursor_paginate(query, %{"cursor_id" => cursor_id, "order" => order}) do
    if String.match?(order, ~r/.*,desc$/) do
      where(query, [q], q.id < ^cursor_id)
    else
      where(query, [q], q.id > ^cursor_id)
    end
  end

  def apply_cursor_paginate(query, %{"cursor_id" => cursor_id}),
    do: where(query, [q], q.id < ^cursor_id)

  def apply_cursor_paginate(query, _), do: query

  def apply_offset(query, %{"offset" => offset}) when is_integer(offset),
    do: offset(query, ^offset)

  def apply_offset(query, _), do: query

  def apply_limit(query, %{"limit" => limit}) when is_integer(limit),
    do: limit(query, ^limit)

  def apply_limit(query, _),
    do: query

  def apply_filter([], query), do: query

  def apply_filter(args, query) when is_list(args),
    do: Enum.reduce(args, query, &apply_filter/2)

 def apply_filter({"order", [order_by, order_direction]}, query) do
  field = String.to_atom(order_by)
  direction = String.to_atom(order_direction)
  order_by(query, [{^direction, ^field}])
end

  def apply_filter({field, :eq, value}, query) when is_atom(field) do
    where(query, [q], field(q, ^field) == ^value)
  end

  def apply_filter({field, :contains, value}, query) when is_atom(field) do
    search_term = "%#{value}%"
    where(query, [q], ilike(field(q, ^field), ^search_term))
  end

  def apply_filter({field, :starts_with, value}, query) when is_atom(field) do
    search_term = "#{value}%"
    where(query, [q], ilike(field(q, ^field), ^search_term))
  end

  def apply_filter({field, :ends_with, value}, query) when is_atom(field) do
    search_term = "%#{value}"
    where(query, [q], ilike(field(q, ^field), ^search_term))
  end

  def apply_filter({field, :in, values}, query) when is_atom(field) and is_list(values) do
    where(query, [q], field(q, ^field) in ^values)
  end

  def apply_filter({field, :gt, value}, query) when is_atom(field) do
    where(query, [q], field(q, ^field) > ^value)
  end

  def apply_filter({field, :lt, value}, query) when is_atom(field) do
    where(query, [q], field(q, ^field) < ^value)
  end

  def apply_filter({field, :gte, value}, query) when is_atom(field) do
    where(query, [q], field(q, ^field) >= ^value)
  end

  def apply_filter({field, :lte, value}, query) when is_atom(field) do
    where(query, [q], field(q, ^field) <= ^value)
  end

  def apply_filter(_, query), do: query

  def build_filter_params(args),
    do: Enum.reduce(args, [], &build_filter_params/2)

  defp build_filter_params({"order", order_filter}, filter),
    do: [{"order", String.split(order_filter, ",")} | filter]

  @ignore_key [
    "limit",
    "offset",
    "pageSize",
    "pageNum",
    "is_include_total",
    "cursor_id",
    "entity_schema",
    "date",
    "time_between",
    "date_between",
    "project",  # We handle this separately in context
    "show_inactive",  # We handle this separately in context
    "error_code",  # We handle this separately in context
    "name"
  ]
  defp build_filter_params({key, _}, filter) when key in @ignore_key,
    do: filter

  @ignore_prefix "opt_"
  defp build_filter_params({@ignore_prefix <> _key, _}, filter),
    do: filter

  defp build_filter_params({key, "in," <> search_filter}, filter) do
    query_builder_filter =
      build_query_builder_filter(String.to_atom(key), :in, String.split(search_filter, ","))

    [query_builder_filter | filter]
  end

  defp build_filter_params({key, search_filter}, filter) do
    [filter_option, val] =
      case String.split(search_filter, ",") do
        [filter_option, val] -> [filter_option, val]
        [val] -> ["eq", val]
      end

    query_builder_filter = build_query_builder_filter(String.to_atom(key), String.to_atom(filter_option), val)

    [query_builder_filter | filter]
  end

  defp build_filter_params(_, filter), do: filter

  defp build_query_builder_filter(key, filter_option, val), do: {key, filter_option, val}
end
