///|
test "find capacity-releasing service first despite reversed input order" {
  let c = fixture()
  let result = plan({ ..c, services: [c.services[1], c.services[0]], })
  assert_true(result.status == "feasible")
  assert_true(result.steps[0].service == "A")
  assert_true(verify(c, result.steps) is None)
  assert_true(plan(c, limit=1).status == "unknown")
}

///|
test "dependency can make an otherwise feasible update impossible" {
  let c = fixture()
  c.services[0] = { ..c.services[0], after: ["B"], }
  assert_true(plan(c).status == "blocked")
}
