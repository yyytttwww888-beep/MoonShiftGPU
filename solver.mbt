///|
/// Read status before consuming steps. A limit is not evidence of infeasibility.
#derive(ToJson)
pub struct Report {
  status : String
  detail : String
  swing : Int32
  states : Int32
  steps : Array[Step]
}

///|
priv struct Slot {
  spec : Service
  index : Int32
  old : Int32
  targets : Array[Int32]
}

///|
priv struct Search {
  slots : Array[Slot]
  nodes : Array[String]
  loc : Array[Int32]
  free : Array[Int32]
  path : Array[Step]
  visited : Map[String, Bool]
  limit : Int32
  mut limited : Bool
}

///|
/// -1 means original, nonnegative entries are final node indices.
/// The position vector determines the entire residual capacity vector.
fn Search::visit(self : Search) -> Bool {
  if self.loc.iter().all(fn(x) { x >= 0 }) {
    return true
  }
  let key = @json.to_json(self.loc).stringify()
  if self.visited.contains(key) {
    return false
  }
  if self.visited.length() >= self.limit {
    self.limited = true
    return false
  }
  self.visited[key] = true
  let pending : Map[String, Bool] = Map([])
  for k, u in self.slots {
    if self.loc[k] < 0 {
      pending[u.spec.name] = true
    }
  }
  for i, u in self.slots {
    let s = u.spec
    if self.loc[i] >= 0 || s.after.iter().any(fn(d) { pending.contains(d) }) {
      continue
    }
    for t in u.targets {
      if self.free[t] < s.new_gpu {
        continue
      }
      self.loc[i] = t
      self.free[t] -= s.new_gpu
      self.free[u.old] += s.old_gpu
      self.path.push({
        service: s.name,
        replica: u.index,
        source: self.nodes[u.old],
        target: self.nodes[t],
        allocate: s.new_gpu,
        release: s.old_gpu,
      })
      if self.visit() {
        return true
      }
      ignore(self.path.pop())
      self.free[u.old] -= s.old_gpu
      self.free[t] += s.new_gpu
      self.loc[i] = -1
      if self.limited {
        return false
      }
    }
  }
  false
}

///|
fn failure(status : String, detail : String, states : Int32) -> Report {
  { status, detail, swing: 0, states, steps: [], }
}

///|
/// Plan one serialized rollout with strict preservation of ready replica counts.
pub fn plan(c : Cluster, limit~ : Int32 = 50000) -> Report {
  if validate(c) is Some(e) {
    return failure("invalid", e, 0)
  }
  if limit < 1 || limit > 500000 {
    return failure("invalid", "limit must be 1..500000", 0)
  }
  let ids : Map[String, Int32] = Map([])
  let nodes = []
  let free = []
  for i, n in c.nodes {
    ids[n.name] = i
    nodes.push(n.name)
    free.push(n.gpus - n.reserved)
  }
  let slots : Array[Slot] = []
  for s in c.services {
    let targets = s.eligible.map(fn(n) { ids[n] })
    for index, n in s.old_nodes {
      let old = ids[n]
      free[old] -= s.old_gpu
      slots.push({ spec: s, index, old, targets, })
    }
  }
  let search : Search = {
    slots,
    nodes,
    loc: Array::make(slots.length(), -1),
    free,
    path: [],
    visited: Map([]),
    limit,
    limited: false,
  }
  let ok = search.visit()
  let states = search.visited.length()
  if search.limited {
    return failure("unknown", "state limit reached", states)
  }
  if !ok {
    return failure("blocked", "no complete plan", states)
  }
  if verify(c, search.path) is Some(e) {
    return failure("internal_error", e, states)
  }
  {
    status: "feasible",
    detail: "replay verified",
    swing: 0,
    states,
    steps: search.path,
  }
}
