///|
test "reject premature release, skipped steps, tampering and partial staging" {
  let c = fixture()
  let a : Step = {
    service: "A",
    replica: 0,
    source: "n1",
    target: "n2",
    allocate: 2,
    release: 4,
  }
  let b : Step = {
    service: "B",
    replica: 0,
    source: "n2",
    target: "n1",
    allocate: 4,
    release: 2,
  }
  assert_true(verify(c, [a, b]) is None)
  for
    plan in [
      [b, a],
      [a],
      [a, a, b],
      [{ ..a, release: 5, }, b],
      [{ ..a, target: "n1", }, b],
      [{ ..a, target: "@swing", }, b],
    ] {
    assert_true(verify(c, plan, swing=2) is Some(_))
  }
}
