///|
/// String boundary for offline JavaScript hosts.
#export_name("solve_json")
pub fn solve_json(input : String) -> String {
  @json.to_json(@gpu.solve(input)).stringify()
}
