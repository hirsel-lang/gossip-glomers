/-
  The order that decides between two writes of one key, proved about the code
  extracted from packages/glomers/version.hirsel.
-/
import Version

namespace glomers.version

theorem newer_iff (a b : Version) :
    newer a b = true ↔
      b.clock < a.clock ∨
      (a.clock = b.clock ∧ (b.node < a.node ∨ (a.node = b.node ∧ b.step < a.step))) := by
  unfold newer
  by_cases h : a.clock = b.clock <;> by_cases g : a.node = b.node <;> simp [h, g]

/-- A write never replaces itself, so a retried message changes nothing. -/
theorem newer_irrefl (a : Version) : newer a a = false := by
  simp [newer]

theorem newer_trans {a b c : Version} (h : newer a b = true) (g : newer b c = true) :
    newer a c = true := by
  rw [newer_iff] at *
  simp only [UInt64.lt_iff_toNat_lt, ← UInt64.toNat_inj] at *
  omega

/-- Of two different versions, one replaces the other. -/
theorem newer_total {a b : Version} (h : a ≠ b) : newer a b = true ∨ newer b a = true := by
  obtain ⟨ac, an, as⟩ := a
  obtain ⟨bc, bn, bs⟩ := b
  rw [newer_iff, newer_iff]
  simp only [ne_eq, Version.mk.injEq, UInt64.lt_iff_toNat_lt, ← UInt64.toNat_inj] at *
  omega

theorem newer_asymm {a b : Version} (h : newer a b = true) : newer b a = false := by
  cases g : newer b a with
  | false => rfl
  | true => exact absurd (newer_trans h g) (by simp [newer_irrefl])

/-- What a node keeps for a key when a write reaches it: `install` in txn.hirsel. -/
def keep (held : Option Version) (w : Version) : Option Version :=
  match held with
  | none => some w
  | some v => if newer w v then some w else some v

theorem keep_swap (held : Option Version) (a b : Version) :
    keep (keep held a) b = keep (keep held b) a := by
  by_cases e : a = b
  · rw [e]
  cases held with
  | none =>
    rcases newer_total e with h | h <;> simp [keep, h, newer_asymm h]
  | some v =>
    cases ha : newer a v <;> cases hb : newer b v <;>
      rcases newer_total e with h | h <;> simp [keep, ha, hb, h, newer_asymm h]
    · simp [newer_trans h hb] at ha
    · simp [newer_trans h ha] at hb

/-- Two nodes that receive the same writes in different orders keep the same one.
    Assumes a version names one write, which `run` in txn.hirsel provides: it
    takes a new clock value for each transaction and numbers its writes. -/
theorem order_does_not_matter {xs ys : List Version} (p : xs.Perm ys) (held : Option Version) :
    xs.foldl keep held = ys.foldl keep held := by
  induction p generalizing held with
  | nil => rfl
  | cons x _ ih => exact ih (keep held x)
  | swap x y l => simp only [List.foldl_cons]; rw [keep_swap]
  | trans _ _ ih₁ ih₂ => exact (ih₁ held).trans (ih₂ held)

/-- A write that arrives again changes nothing. -/
theorem keep_twice (held : Option Version) (w : Version) :
    keep (keep held w) w = keep held w := by
  cases held with
  | none => simp [keep, newer_irrefl]
  | some v => cases h : newer w v <;> simp [keep, h, newer_irrefl]

end glomers.version

#print axioms glomers.version.order_does_not_matter
#print axioms glomers.version.keep_twice
