///|
/// A local explanation of one terminal branch, never a proposed rollout.
#derive(ToJson)
pub struct DeadEnd {
  prefix : Array[Step]
  free : Map[String, Int32]
  blockers : Array[Blocker]
}

///|
/// Shortage is per eligible destination, not a global lower bound.
#derive(ToJson)
pub struct Blocker {
  service : String
  replica : Int32
  waiting_for : Array[String]
  shortage : Map[String, Int32]
}

///|
fn Search::record(self : Search, pending : Map[String, Bool]) -> Unit {
  if self.dead is Some(d) && d.prefix.length() >= self.path.length() {
    return
  }
  let free : Map[String, Int32] = Map([])
  for i, n in self.nodes {
    free[n] = self.free[i]
  }
  let blockers : Array[Blocker] = []
  for i, u in self.slots {
    if self.loc[i] >= 0 {
      continue
    }
    let s = u.spec
    let waiting_for = s.after.filter(fn(d) { pending.contains(d) })
    let shortage : Map[String, Int32] = Map([])
    for n in s.eligible {
      if free[n] < s.new_gpu {
        shortage[n] = s.new_gpu - free[n]
      }
    }
    if s.staging && self.loc[i] == -1 && free["@swing"] < s.new_gpu {
      shortage["@swing"] = s.new_gpu - free["@swing"]
    }
    blockers.push({ service: s.name, replica: u.index, waiting_for, shortage, })
  }
  self.dead = Some({ prefix: self.path.copy(), free, blockers, })
}
