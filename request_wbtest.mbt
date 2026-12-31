///|
test "strict wire format rejects duplicate fields, unknown constraints and missing data" {
  let c = fixture()
  let q : Request = {
    nodes: c.nodes,
    services: c.services,
    max_swing: 0,
    limit: 500,
  }
  let input = @json.to_json(q).stringify()
  assert_true(solve(input).status == "feasible")
  for
    raw in [
      "",
      "null",
      "{}",
      "{\"other\":1," + input[1:].to_owned(),
      "{\"limit\":1," + input[1:].to_owned(),
    ] {
    assert_true(solve(raw).status == "invalid")
  }
}
