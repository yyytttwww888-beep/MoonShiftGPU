///|
/// Find the least size of ONE temporary node. A budget applies across all
/// probes. The first unknown invalidates any claim of a proven minimum.
pub fn minimum(
  c : Cluster,
  max_swing~ : Int32 = 8,
  limit~ : Int32 = 50000,
) -> Report {
  if max_swing < 0 || max_swing > 4096 || limit < 1 || limit > 500000 {
    return failure("invalid", "invalid search bounds", 0)
  }
  let mut used = 0
  let mut lo = 0
  let mut hi = max_swing
  let mut dead = None
  let mut best : Report? = None
  while lo <= hi {
    if used >= limit {
      return failure("unknown", "minimum not proven within state limit", used)
    }
    let mid = if lo == 0 { 0 } else { (lo + hi) / 2 }
    let r = plan(c, swing=mid, limit=limit - used)
    used += r.states
    match r.status {
      "feasible" => {
        best = Some(r)
        hi = mid - 1
      }
      "blocked" => {
        dead = r.dead_end
        lo = mid + 1
      }
      _ => return { ..r, states: used, }
    }
  }
  match best {
    Some(r) => { ..r, states: used, detail: "minimum swing capacity proven", }
    None =>
      {
        ..failure("blocked", "no plan within configured swing bound", used),
        swing: max_swing,
        dead_end: dead,
      }
  }
}
