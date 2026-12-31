///|
fn fixture() -> Cluster {
  {
    nodes: [
      { name: "n1", gpus: 4, reserved: 0, },
      { name: "n2", gpus: 4, reserved: 0, },
    ],
    services: [
      {
        name: "A",
        old_nodes: ["n1"],
        old_gpu: 4,
        new_gpu: 2,
        eligible: ["n1", "n2"],
        after: [],
        staging: true,
      },
      {
        name: "B",
        old_nodes: ["n2"],
        old_gpu: 2,
        new_gpu: 4,
        eligible: ["n1", "n2"],
        after: [],
        staging: true,
      },
    ],
  }
}

///|
test "reject duplicate names, overcommit, unknown targets and cycles" {
  let c = fixture()
  assert_true(validate(c) is None)
  let a = c.services[0]
  let b = c.services[1]
  for
    invalid in [
      [a, a],
      [a, { ..b, old_nodes: ["n1"], }],
      [{ ..a, eligible: ["z"], }, b],
      [{ ..a, after: ["B"], }, { ..b, after: ["A"], }],
    ] {
    assert_true(validate({ ..c, services: invalid, }) is Some(_))
  }
}
