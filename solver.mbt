///|
/// Read status before consuming steps. A limit is not evidence of infeasibility.
#derive(ToJson)
pub struct Report {
  status : String
  detail : String
  swing : Int32
  states : Int32
  dead_end : DeadEnd?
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
  mut dead : DeadEnd?
}

///|
/// -1 means original, -2 means on the swing node, otherwise a final node.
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
  // For a given service, two pending copies on the same source have
  // identical demand, targets and dependency effects. Choose one representative.
  let tried : Map[String, Map[Int32, Bool]] = Map([])
  let mut moved = false
  for i, u in self.slots {
    let s = u.spec
    if self.loc[i] >= 0 || s.after.iter().any(fn(d) { pending.contains(d) }) {
      continue
    }
    let prev = self.loc[i]
    let spare = self.nodes.length() - 1
    let src = if prev == -2 { spare } else { u.old }
    let sources = match tried.get(s.name) {
      Some(m) => m
      None => {
        let m = Map([])
        tried[s.name] = m
        m
      }
    }
    if sources.contains(src) {
      continue
    }
    sources[src] = true
    let released = if prev == -2 { s.new_gpu } else { s.old_gpu }
    for t in u.targets {
      if t == spare && prev == -2 {
        continue
      }
      if self.free[t] < s.new_gpu {
        continue
      }
      moved = true
      self.loc[i] = if t == spare { -2 } else { t }
      self.free[t] -= s.new_gpu
      self.free[src] += released
      self.path.push({
        service: s.name,
        replica: u.index,
        source: self.nodes[src],
        target: self.nodes[t],
        allocate: s.new_gpu,
        release: released,
      })
      if self.visit() {
        return true
      }
      ignore(self.path.pop())
      self.free[src] -= released
      self.free[t] += s.new_gpu
      self.loc[i] = prev
      if self.limited {
        return false
      }
    }
  }
  if !moved {
    self.record(pending)
  }
  false
}

///|
fn failure(status : String, detail : String, states : Int32) -> Report {
  { status, detail, swing: 0, states, steps: [], dead_end: None, }
}

///|
/// Plan one serialized rollout with strict preservation of ready replica counts.
pub fn plan(c : Cluster, swing~ : Int32 = 0, limit~ : Int32 = 50000) -> Report {
  if validate(c) is Some(e) {
    return failure("invalid", e, 0)
  }
  if limit < 1 || limit > 500000 {
    return failure("invalid", "limit must be 1..500000", 0)
  }
  if swing < 0 || swing > 4096 {
    return failure("invalid", "swing must be 0..4096", 0)
  }
  let ids : Map[String, Int32] = Map([])
  let nodes = []
  let free = []
  for i, n in c.nodes {
    ids[n.name] = i
    nodes.push(n.name)
    free.push(n.gpus - n.reserved)
  }
  nodes.push("@swing")
  free.push(swing)
  let slots : Array[Slot] = []
  for s in c.services {
    let targets = s.eligible.map(fn(n) { ids[n] })
    if s.staging && swing >= s.new_gpu {
      targets.push(nodes.length() - 1)
    }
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
    dead: None,
  }
  let ok = search.visit()
  let states = search.visited.length()
  if search.limited {
    return failure("unknown", "state limit reached", states)
  }
  if !ok {
    return {
      ..failure("blocked", "no complete plan", states),
      swing,
      dead_end: search.dead,
    }
  }
  if verify(c, search.path, swing~) is Some(e) {
    return failure("internal_error", e, states)
  }
  {
    status: "feasible",
    detail: "replay verified",
    swing,
    states,
    steps: search.path,
    dead_end: None,
  }
}
