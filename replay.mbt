///|
/// Replace one replica. Wait for readiness and drain the source before continuing.
#derive(ToJson, FromJson, Eq)
pub(all) struct Step {
  service : String
  replica : Int32
  source : String
  target : String
  allocate : Int32
  release : Int32
}

///|
/// Replay independently of the search. No source credit until the new copy fits.
/// A swing node is temporary and must be empty at the end.
pub fn verify(c : Cluster, steps : Array[Step], swing~ : Int32 = 0) -> String? {
  if validate(c) is Some(e) {
    return Some(e)
  }
  if swing < 0 || swing > 4096 {
    return Some("invalid swing capacity")
  }
  let free : Map[String, Int32] = Map([])
  let locations : Map[String, Array[String]] = Map([])
  let finished : Map[String, Array[Bool]] = Map([])
  let specs : Map[String, Service] = Map([])
  for n in c.nodes {
    free[n.name] = n.gpus - n.reserved
  }
  free["@swing"] = swing
  for s in c.services {
    specs[s.name] = s
    locations[s.name] = s.old_nodes.copy()
    finished[s.name] = Array::make(s.old_nodes.length(), false)
    for n in s.old_nodes {
      free[n] = free[n] - s.old_gpu
    }
  }
  for i, m in steps {
    let bad = "invalid step " + (i + 1).to_string()
    guard specs.get(m.service) is Some(s) else { return Some(bad) }
    let r = m.replica
    if r < 0 ||
      r >= s.old_nodes.length() ||
      finished[s.name][r] ||
      locations[s.name][r] != m.source {
      return Some(bad)
    }
    for d in s.after {
      if finished[d].contains(false) {
        return Some(bad + " (dependency)")
      }
    }
    if m.target == "@swing" {
      if !s.staging || m.source == "@swing" {
        return Some(bad)
      }
    } else if !s.eligible.contains(m.target) {
      return Some(bad)
    }
    let cost = if m.source == "@swing" { s.new_gpu } else { s.old_gpu }
    if m.allocate != s.new_gpu ||
      m.release != cost ||
      free[m.target] < m.allocate {
      return Some(bad + " (capacity or demand)")
    }
    free[m.target] = free[m.target] - m.allocate
    free[m.source] = free[m.source] + cost
    locations[s.name][r] = m.target
    finished[s.name][r] = m.target != "@swing"
  }
  for s in c.services {
    if finished[s.name].contains(false) {
      return Some("incomplete: " + s.name)
    }
  }
  None
}
