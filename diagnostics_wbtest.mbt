///|
test "diagnose GPU fragmentation after a partial plan" {
  let c = fixture()
  c.services[1] = { ..c.services[1], eligible: ["n2"], after: ["A"], }
  let r = minimum(c, max_swing=0)
  assert_true(r.status == "blocked" && r.steps.is_empty())
  guard r.dead_end is Some(d) else { fail("missing diagnostics") }
  assert_true(d.prefix.length() == 1 && d.free["n1"] == 4 && d.free["n2"] == 0)
  assert_true(d.blockers[0].shortage["n2"] == 4)
}
