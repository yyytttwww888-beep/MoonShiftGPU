///|
/// Whole GPU units. Reserved capacity includes everything outside the rollout.
#derive(ToJson, FromJson)
pub(all) struct Node {
  name : String
  gpus : Int32
  reserved : Int32
}

///|
/// Each entry in old_nodes is one independent, initially ready replica.
#derive(ToJson, FromJson)
pub(all) struct Service {
  name : String
  old_nodes : Array[String]
  old_gpu : Int32
  new_gpu : Int32
  eligible : Array[String]
  after : Array[String]
  staging : Bool
}

///|
/// A static snapshot. No connections to live infrastructure.
#derive(ToJson, FromJson)
pub(all) struct Cluster {
  nodes : Array[Node]
  services : Array[Service]
}

///|
/// Reject overcommit and ambiguous references before exploring any states.
pub fn validate(c : Cluster) -> String? {
  if c.nodes.is_empty() || c.nodes.length() > 128 {
    return Some("expected 1..128 nodes")
  }
  if c.services.is_empty() || c.services.length() > 64 {
    return Some("expected 1..64 services")
  }
  let free : Map[String, Int32] = Map([])
  for n in c.nodes {
    if n.name.trim().is_empty() || free.contains(n.name) || n.name == "@swing" {
      return Some("invalid or duplicate node: " + n.name)
    }
    if n.gpus < 1 || n.gpus > 4096 || n.reserved < 0 || n.reserved > n.gpus {
      return Some("invalid GPU capacity: " + n.name)
    }
    free[n.name] = n.gpus - n.reserved
  }
  let names : Map[String, Bool] = Map([])
  let mut total = 0
  for s in c.services {
    if s.name.trim().is_empty() || names.contains(s.name) {
      return Some("invalid or duplicate service: " + s.name)
    }
    names[s.name] = true
    if s.old_gpu < 1 || s.new_gpu < 1 || s.new_gpu > 4096 || s.old_gpu > 4096 {
      return Some("invalid GPU demand: " + s.name)
    }
    if s.eligible.is_empty() || s.old_nodes.is_empty() {
      return Some("missing placement: " + s.name)
    }
    let allowed : Map[String, Bool] = Map([])
    for n in s.eligible {
      if !free.contains(n) || allowed.contains(n) {
        return Some("unknown or duplicate eligible node: " + n)
      }
      allowed[n] = true
    }
    for n in s.old_nodes {
      total += 1
      if total > 64 {
        return Some("limit of 64 replicas exceeded")
      }
      guard free.get(n) is Some(left) else {
        return Some("unknown source: " + n)
      }
      if left < s.old_gpu {
        return Some("initial overcommit: " + n)
      }
      free[n] = left - s.old_gpu
    }
  }
  let done : Map[String, Bool] = Map([])
  for s in c.services {
    let deps : Map[String, Bool] = Map([])
    for d in s.after {
      if !names.contains(d) || deps.contains(d) {
        return Some("unknown or duplicate dependency: " + d)
      }
      deps[d] = true
    }
  }
  for _ in c.services {
    for s in c.services {
      if s.after.iter().all(fn(d) { done.contains(d) }) {
        done[s.name] = true
      }
    }
  }
  if done.length() != names.length() {
    return Some("dependency cycle")
  }
  None
}
