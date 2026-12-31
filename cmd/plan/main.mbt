///|
fn main {
  guard @env.args() is [_, input] else {
    println("Usage: moon run cmd/plan -- \"$(cat examples/swap.json)\"")
    @env.exit(64)
  }
  let r = @gpu.solve(input)
  println(@json.to_json(r).stringify(indent=2))
  match r.status {
    "feasible" => ()
    "blocked" => @env.exit(2)
    "unknown" => @env.exit(3)
    "invalid" => @env.exit(4)
    _ => @env.exit(5)
  }
}
