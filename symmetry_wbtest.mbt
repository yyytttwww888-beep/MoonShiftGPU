///|
test "ten equivalent replicas can be disproved in just ten states" {
  let c = full()
  c.nodes[0] = { name: "box", gpus: 20, reserved: 0, }
  c.services[0] = {
    ..c.services[0],
    old_nodes: Array::make(10, "box"),
    old_gpu: 1,
    new_gpu: 2,
    staging: false,
  }
  let r = plan(c, limit=10)
  assert_true(r.status == "blocked" && r.states == 10)
}
