///|
/// One portable format shared by the CLI, embedded API and browser build.
#derive(FromJson, ToJson)
pub(all) struct Request {
  nodes : Array[Node]
  services : Array[Service]
  max_swing : Int32
  limit : Int32
}

///|
/// Strict input: do not silently drop placement constraints unknown to this version.
pub fn solve(input : String) -> Report {
  let raw = @json.parse(input[:], reject_duplicate_keys=true) catch {
    e => return failure("invalid", e.to_string(), 0)
  }
  let req : Request = @json.from_json(raw) catch {
    e => return failure("invalid", e.to_string(), 0)
  }
  if raw != @json.to_json(req) {
    return failure("invalid", "unexpected fields or inexact numbers", 0)
  }
  minimum(
    { nodes: req.nodes, services: req.services, },
    max_swing=req.max_swing,
    limit=req.limit,
  )
}
