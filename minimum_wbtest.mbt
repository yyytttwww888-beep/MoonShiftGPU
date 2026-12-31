///|
fn full() -> Cluster {
  {
    nodes: [{ name: "box", gpus: 4, reserved: 0, }],
    services: [
      {
        name: "model",
        old_nodes: ["box"],
        old_gpu: 4,
        new_gpu: 3,
        eligible: ["box"],
        after: [],
        staging: true,
      },
    ],
  }
}

///|
test "minimal swing node must be returned empty" {
  let c = full()
  let r = minimum(c)
  assert_true(r.swing == 3 && r.steps.length() == 2)
  assert_true(r.steps[1].source == "@swing" && r.steps[1].release == 3)
  assert_true(verify(c, r.steps, swing=3) is None)
  assert_true(verify(c, r.steps, swing=2) is Some(_))
  assert_true(minimum(c, max_swing=2).status == "blocked")
  assert_true(minimum(c, limit=1).status == "unknown")
}

///|
test "temporary capacity is neither final capacity nor universally compatible" {
  let c = full()
  c.services[0] = { ..c.services[0], new_gpu: 5, }
  assert_true(minimum(c).status == "blocked")
  c.services[0] = { ..c.services[0], new_gpu: 4, staging: false, }
  assert_true(minimum(c).status == "blocked")
}
