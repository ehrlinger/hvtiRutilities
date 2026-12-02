# Correcting a delivered study checkpoint: design

- **Date:** 2026-12-02
- **Status:** design. John took the recommended option on all six decisions
  under section 2, each marked **(decided)**. The rest of the design is open
  to review on this PR. Not implemented. Amended 2026-12-02 after a Codex
  review of #331: on the withdrawal route, `"reuse"` copies the original's
  tree into a new commit rather than tagging the withdrawn commit (section
  6.1). Implementation plan: `2026-12-02-checkpoint-correction-plan.md`;
  five amendments recorded there.
- **Scope:** `study_checkpoint_correct()` and `study_checkpoint_carry()` in
  hvtiRutilities (core); Part C delivery and the folder-split procedure in
  `qhsprograms` (institution layer).
- **Builds on:** `2026-09-24-study-checkpoint-design.md` (here "the checkpoint
  design"): D3 append-only `main` and immutable tags, §3.2 repository naming,
  D6a unverified identity, D7 the split between core and institution layer, §6.1
  failure rules, §7 the outbox. It also builds on `study_checkpoint_withdraw()`
  (#330), the undelivered case. Companion: `Projects/StudyTracker Workspace
  API - Spec.md` in the vault (here "the API spec").

## 1. Problem

On 2026-12-01 a `manuscript_accepted` checkpoint was filed in the folder of
one ST when it belonged to another, because one study folder served both.
It was caught before the study had a remote and withdrawn with
`study_checkpoint_withdraw()`. That function deliberately refuses anything
delivered: a pushed tag never moves, and once ST has a record, deleting the
local entry would leave the two out of step.

The intended workflow makes that refusal the common case. `study-setup`
creates each study's `CORR_STUDIES` repository, and every checkpoint commits
and pushes. So most future mistakes, and every folder split, will be found
**after** delivery, and nothing supports a correction yet. The `hvtiR` article on splitting
study folders flags the gap; this design fills it.

### 1.1 The cases

| Case | Example | Snapshot right? | Lands in |
|---|---|---|---|
| **Wrong ST** | filed in ST A's folder, belongs to ST B | n/a: wrong study | another study folder and repository |
| **Wrong kind** | `manuscript_submitted` recorded, it was `revision_submitted` | yes | same study |
| **Wrong date, note or attributes** | `occurred_at` a week off; wrong journal | yes | same study |
| **Wrong snapshot** | taken before the final edits; wrong folder state | no | same study |
| **Should not exist** | the event did not happen | n/a | same study |

### 1.2 Constraints

- History stays append-only and tamper-evident: no force push; a pushed tag
  never moves or disappears (D3; ADO denies force push and tag deletion).
- A correction is visible in both the git history and Study Tracker.
- It works when the right ST is a different study folder, including after a
  folder split that happens once the remote exists.
- The ST Workspace API does not exist. What it would have to support is stated
  as requirements (section 9), not assumed.

## 2. Decisions

| # | Decision | Reason |
|---|---|---|
| C1 | **(decided)** A correction is a new outbox entry, `type: correction`, plus an annotated tag `corrected-<n>` **added** to the original commit. It takes no new snapshot. Any replacement is an ordinary checkpoint carrying `supersedes: <checkpoint_id>`. | Adding a tag is the one git write that changes nothing already pushed. `study_reopen()` already tags an existing commit without a snapshot, so the pattern exists. Every commit stays a snapshot of the study. |
| C2 | **(decided)** Wrong ST: the destination study takes a **fresh snapshot** with `occurred_at` set back to the event's date, and records `carried_from` (origin ST, `checkpoint_id`, repository, commit, tag). | The origin commit cannot move into another repository. The pointer keeps the code as it stood at the event traceable, and the fresh snapshot gives the destination study its own history. |
| C3 | **(decided)** When ST never received the original, it receives neither the original nor the void. The original is marked `st: withdrawn` and only the replacement is posted. | A checkpoint can write task status (API spec §3.3, `task_status_written`). Posting a wrong record and then voiding it would change the wrong study's tasks, even briefly. Git keeps the full trail. |
| C4 | **(decided)** Folder split: **the original ST's subfolder keeps** `.checkpoint/` and the existing remote. The other subfolder runs `study-setup` and gets a new repository. | The history and the repository already belong to the original ST. §3.2 already says a renamed folder does not rename the repository. |
| C5 | **(decided)** `study_checkpoint_correct()` is the one call for any mistake. It **routes**: an entry that can still be withdrawn is withdrawn (#330); any other gets the void path of C1. `study_checkpoint_withdraw()` stays as the lower-level call and keeps refusing delivered entries. | Users should not have to know the delivery state before choosing a function, and a partly delivered entry (git yes, ST no) is easy to get wrong. |
| C6 | **(decided)** Wrong ST takes **two calls**, one per study: `study_checkpoint_correct(id, reason, moved_to = <B>)` in A, then `study_checkpoint_carry()` in B. | Each call locks and writes one study, as every other core call does. A single call writing two studies would need to recover when it fails halfway across them. |

## 3. User surface

### 3.1 `study_checkpoint_correct()`

```r
study_checkpoint_correct(
  id, reason,
  kind = NULL, occurred_at = NULL, note = NULL, attributes = NULL,
  snapshot = c("reuse", "new"),
  action = c("replace", "void"),
  moved_to = NULL,
  root = study_root()
)
```

- `id`: the wrong entry's `checkpoint_id`. `reason` is required free text,
  with the same notice about patient information as `note` (§5.1a of the
  checkpoint design).
- `action = "replace"` (the default) voids the original and records a
  replacement in this study. The replacement copies the original's `kind`,
  `occurred_at`, `note` and `attributes`, and the arguments given override
  them. It is an error if nothing changes: no override differs and
  `snapshot = "reuse"`.
- `snapshot = "reuse"` keeps the **original's tree**: the tree was right,
  only the metadata was wrong. On the void route it tags the original commit
  itself. On the withdrawal route that commit comes off `main` and must never
  reach the remote, so the tree is copied into a new commit instead (section
  6.1). `snapshot = "new"` takes a
  fresh snapshot of the study as it is now. Its `committed_at` shows when it
  was taken and `occurred_at` keeps the event's date. A state that is gone
  cannot be recovered; the fresh snapshot is the best evidence there is now,
  and the original commit stays in the history beside it.
- `action = "void"` voids with no replacement, for an event that did not
  happen.
- `moved_to = <st_id>` (wrong ST) implies `action = "void"`; giving a
  replacement field with it is an error. The ST number is recorded on the
  correction so that `study_checkpoint_carry()` in the other study can check
  it (section 3.2). On the withdrawal route there is no correction entry, so
  `moved_to` is recorded on the withdrawn entry instead (amendment 3).
- Returns the correction entry (and the replacement's `study_checkpoint`
  object, when there is one) invisibly, with a print method.

**Refused**, before anything is written: closure and reopening entries
(section 10, item 6), entries that are `abandoned`, `withdrawn` or already
corrected (`corrected_by` set), and correction entries themselves.

**Resume exception:** an entry that is corrected or withdrawn, carries
`replaced_by`, and whose replacement is missing or `abandoned` is not
refused. Calling `study_checkpoint_correct()` again with the same arguments
records the replacement only.

### 3.2 `study_checkpoint_carry()`

```r
study_checkpoint_carry(from, id, occurred_at = NULL, note = NULL,
                       attributes = NULL, root = study_root())
```

Run in the destination study B. It reads the origin study's
`.checkpoint/log.yml` at `from` **read-only, with no lock**, as
`study_status()` does, and requires an entry `id` corrected with `moved_to`
equal to B's ST number, or an entry `id` that was withdrawn with `moved_to`
equal to B's ST number (the withdrawal route records it on the withdrawn
entry itself). That forces the order: correct first, carry second. When
the origin was withdrawn, `carried_from` has no `git_commit` or `tag`: the
withdrawn commit was taken off A's `main` and never pushed, and its tag was
deleted, so there is nothing to point at.
It then takes a normal manual checkpoint (a fresh snapshot of B) with the
origin's `kind`, and with `occurred_at`, `note` and `attributes` taken from the
origin entry unless given. The entry records:

```yaml
  supersedes: 5b7e...                 # the origin checkpoint_id
  carried_from:
    st_id: 1001
    checkpoint_id: 5b7e...
    repository: st-1001-example       # from the origin's checkpoint: remote:
    git_commit: 3f320a7
    tag: manuscript_accepted-1
```

`carried_from` also goes into B's `CHECKPOINT.yml` and the tag message, so the
pointer is in B's git history, not only in its log. Carrying the same
`id` twice into one study is an error.

### 3.3 Display

- `study_status()` keeps one `checkpoints` row. Voided originals are
  excluded from `recorded`, as withdrawn ones are now, and counted:
  `5 recorded (last manuscript_accepted-2, 2026-11-30); 1 corrected; 1 moved to ST1002; 1 withdrawn`.
  A correction not yet pushed counts in `not pushed`, and one not yet posted
  counts in `not in ST`.
- `.cp_log_frame()` gains `corrects` and `supersedes` columns.
- The qhsprograms CLI gets `study-checkpoint --correct ID --reason ...` and
  `--carry-from DIR --id ID`. Adding these belongs in that repository's own plan.

## 4. Git artifacts

- **Correction tag:** `corrected-<n>`, annotated, on the original entry's
  `git_commit`. `n` counts corrections in the study, as `reopened-<n>` counts
  reopenings. Its message carries `correction_id`, `corrects` (the original
  `checkpoint_id` and tag), `action`, `reason`, `moved_to` and `replaced_by`.
  The original tag stays where it is.
- **Replacement, reuse:** a second tag on the original commit under the normal
  naming, for example `revision_submitted-1`, or `manuscript_accepted-2`
  when only the date was wrong. Its message carries `supersedes`. No commit.
- **Replacement, new:** a normal snapshot commit on `main`; its
  `CHECKPOINT.yml` carries `supersedes`.
- **Automatic kinds** have `git_commit: null`, so a correction of one has no
  tag; its outbox entry and ST record are the trail.
- Closure state (§6.4 of the checkpoint design) reads only the `closed-*` and
  `reopened-*` tags and does not change.

Reading the history afterwards, `git tag --points-at <commit>` on a corrected
commit shows the original tag beside `corrected-<n>`. `git show corrected-<n>`
says why and what replaced it.

## 5. The outbox

A correction entry:

```yaml
- type: correction
  correction_id: 2a90...         # UUID, client-generated
  st_id: 1001
  workspace_id: 7c1e2b0a-...
  corrects: 5b7e...              # the original checkpoint_id
  action: void                   # void | replace
  reason: recorded under ST1001, belongs to ST1002
  corrected_at: 2026-12-02T14:05:00Z
  moved_to: 1002                 # or null
  replaced_by: null              # the replacement checkpoint_id, or null
  git_commit: 3f320a7            # the ORIGINAL commit the tag names; local only
  tag: corrected-1               # local only
  state: committed               # local only
  delivery:
    git: delivered
    st: pending
```

The original entry gains `corrected_by: <correction_id>`. Its state and
delivery fields keep their values, except as C3 says: if `delivery.st` was
`pending`, it becomes `withdrawn`, and so does the correction's.

**Local only, never posted:** add `git_commit` and `tag` on a correction,
and `corrected_by`, to the §7 list. `supersedes` and `carried_from` are
posted, if the API accepts them (section 9).

### 5.1 Order and atomicity

All of it runs under the checkpoint lock, after `.cp_reconcile()`, with the
same all-or-nothing rule as §6.1 of the checkpoint design:

1. Validate and choose the route (section 6).
2. Generate `correction_id`, and for a replacement its `checkpoint_id`.
   Append the correction entry, and the replacement entry if there is one,
   with `state: committing`, in one atomic log write.
3. Write the `corrected-<n>` tag and commit the correction, then record the
   replacement as its own transaction. A crash in between leaves the original
   voided with no replacement, which is safe: there are never two live
   records.
4. Mark each `committed` as its transaction completes, and set `corrected_by`
   on the original with the correction.
5. Deliver, as any other entry.

Reconciliation extends to the new type. A `committing` correction whose
`correction_id` is in a tag message is completed. One whose ID is in no tag is
`abandoned`, and the replacement abandons with it. A replacement without its
correction is never delivered, so `supersedes` never points at a record that
was not voided.

A committed correction always leaves its original with `corrected_by` set
(and `delivery.st: withdrawn` when the correction's is), even after a crash
between the tag and the log write: reconciliation links them. A crashed
replacement is resumed as section 3.1 says.

## 6. Routing and how it fits with withdrawal

`study_checkpoint_correct()` chooses the route from the entry and the remote,
after a fetch:

| Entry's state | Route |
|---|---|
| git and ST not delivered, and the remote does not hold its commit (or there is no remote) | **withdraw** (#330): commit off `main`, local tag deleted, `state: withdrawn`; records `replaced_by` and, when given, `moved_to` on the withdrawn entry (carry accepts it); no correction entry. The replacement, if any, is then recorded as a checkpoint with `supersedes`: a fresh snapshot for `"new"`, and for `"reuse"` a new commit built from the withdrawn commit's tree (section 6.1). No `corrected-<n>` tag, since nothing is left to mark. |
| delivered to git or ST, or the remote holds the commit, or another tag names it | **void** (C1): `corrected-<n>` tag and a correction entry |
| remote unreachable, and the entry is not known to be delivered | **stop**, as withdraw stops: the call cannot tell whether the commit is already out |

The route the function uses is printed, so the user sees which one happened.

### 6.1 `"reuse"` on the withdrawal route

The withdrawn commit must stay off the remote (decided for #330: after a
withdrawal and a later push, the remote does not hold it). So a replacement
there never names that commit, and it is never an ancestor of anything
pushed. Instead:

1. Before withdrawing, read the original commit's tree id
   (`git rev-parse <commit>^{tree}`). The object stays in the clone; the
   withdrawal only moves `main`.
2. Withdraw, as #330 does.
3. Build the replacement's tree from that tree with `CHECKPOINT.yml`
   rewritten for the replacement: its own `checkpoint_id`, kind, dates,
   `supersedes`, and `committed_at` now. Every other file is the original's,
   byte for byte, so the `files:` hashes are unchanged.
4. Put that tree in the index and working tree without moving `main`
   (`git read-tree -u --reset`), rewrite `CHECKPOINT.yml`, then commit on the
   current tip of `main` and tag it under the normal naming (the usual
   commit-and-tag).

The replacement then has the content the user chose to reuse, on `main`,
with no path back to the withdrawn commit. A crash between steps 2 and 4
leaves the original withdrawn and the replacement `committing`, which
reconciliation marks `abandoned`. The original is withdrawn and carries
`replaced_by`, so calling `study_checkpoint_correct()` again with the same
arguments records the replacement only (section 3.1, resume exception).

### 6.2 Changes to `study_checkpoint_withdraw()`

What this design needs from it:

- A replacement made with `snapshot = "reuse"` on the **void** route shares its commit with the original.
  Withdrawing that replacement while it is undelivered must delete **only its
  tag**: the commit belongs to the original, which is already on `main`. Today
  `.cp_withdraw_plan()` stops when another tag names the commit. It should
  instead skip dropping the commit when the entry does not own it, that is,
  when no `CHECKPOINT.yml` in the commit names its `checkpoint_id`.
- Its `.cp_withdraw_check()` keeps refusing corrections (they are not
  checkpoints). A correction that turns out to be wrong is not undone: record
  the right checkpoint again with `study_checkpoint()` (section 10, item 5).

## 7. Delivery

### 7.1 Git

There are no changes to `.cp_push_refs()`. A correction entry is pending like
any other, and its tag is pushed with the rest. Divergence replay already
retags entries whose `git_commit` was replayed. A correction entry points at
the original's commit, so the heal map moves its tag with the original when an
unpushed original is replayed. `corrected-<n>` renumbers on a clash between
copies, as numbered tags already do.

D6a applies unchanged: with `identity_verified: false`, corrections stay
local, as everything else does.

### 7.2 Study Tracker (Part C of the qhsprograms checkpoint-layer plan)

The posting order is the log's order, as now. Added rules:

- `type: correction` with `delivery.st: pending` is posted as a correction
  record (section 9). Its posted body is `correction_id`, `st_id`,
  `workspace_id`, `corrects`, `action`, `reason`, `corrected_at`, `moved_to`,
  `replaced_by`.
- A replacement checkpoint posts as a Checkpoint with `supersedes` and,
  for a carried checkpoint, `carried_from`.
- Entries with `delivery.st: withdrawn` are skipped, as Part C already
  specifies for withdrawn checkpoints. Under C3 that now also covers a
  corrected original that was never posted, and its correction.
- **Cross-study order is not guaranteed.** B's carried checkpoint can reach ST
  before A's correction does, so for a while ST shows the event live in both
  studies. That is acceptable: both records exist and the void arrives on A's
  next delivery. `study_status()` in A shows the pending correction.

## 8. Folder split after a remote exists

A folder registered as ST A also held ST B's work. The aim is one subfolder per
ST. The paths below are placeholders.

1. **In the folder, before anything moves:** run `study_status()` and deliver
   anything pending (`study_checkpoint_push()`). No checkpoint session may be
   running: the lock must be free.
2. **Void what belongs to B**, oldest first:
   `study_checkpoint_correct(<id>, reason = "belongs to ST B", moved_to = B)`.
   Push.
3. **Make A's subfolder the study root.** Move A's files, `_study.yml` and the whole
   `.checkpoint/` directory into `<parent>/<A subfolder>/`, keeping their
   relative paths. The clone moves intact, its remote URL is unchanged, and
   the repository keeps its old name (§3.2). The workspace's new location
   reaches ST as an Observation (API spec §3.2), not as a checkpoint.
4. **Set up B.** Move B's files into `<parent>/<B subfolder>/` and run
   `study-setup` there for ST B. That gives a new `_study.yml`, a new
   `st-<B>-<slug>` repository and `workspace_created`.
5. **Carry**, in B, oldest first:
   `study_checkpoint_carry(from = "<parent>/<A subfolder>", id = <id>)`.
6. **A's next checkpoint** shows B's files as deletions in its diff. Nothing
   forces a checkpoint at the split. If one is wanted, use the `adhoc` kind
   once it exists (checkpoint design open item 2).

The parent folder holds no `_study.yml` afterwards. Nested studies are not
supported, which is why C4 moves A into its own subfolder rather than leaving
it at the parent.

The `hvtiR` article on splitting folders should link this section once it is
implemented, in place of its "not yet supported" note.

## 9. What the ST Workspace API would need

The API spec marks Checkpoint **append-only** and has no void or supersede.
These are requirements to add to it, not features it has:

1. **A correction resource**, append-only:
   `POST /studies/{stId}/checkpoint-corrections`, with the body in section
   7.2. It is idempotent on `correction_id` (§4.2). `GET .../checkpoints`
   returns each checkpoint with `corrected_by` (or a `voided` flag) rather
   than hiding it.
2. **The task-status write is reversed.** When a voided checkpoint had set a
   task status (§6 mapping), the server sets it back to what it would be
   without that checkpoint, using the study's other live checkpoints of that
   task type. The correction and the status change are audited together.
3. **`supersedes` and `carried_from`** are optional fields on Checkpoint. The
   server stores them and does **not** require that the referenced
   `checkpoint_id` exists in ST: under C3, and across studies, it may never
   have been posted.
4. **`moved_to` across studies.** The correction is posted to A's ST
   number and names B. Whether the server should link the two records (a
   StudyLink kind, say `checkpoint_moved`) is the maintenance group's choice.
5. **Replacement of a delivered correction.** A resume repoints `replaced_by`
   on a correction that may already be delivered, so ST must accept a later
   replacement for a correction (append-only, never an edit).
6. **Role.** Corrections should need at least `Checkpoint.Write`. Whether a
   void of a mapped kind should need more (for example `Study.Close`, which
   gates closure corrections) is the maintenance group's choice.

## 10. Open items

1. **The API requirements in section 9** go to the maintenance group with the
   API spec. Until the API exists, corrections stay `st: pending`, as
   everything else does.
2. **CLI wording** in qhsprograms (`--correct`, `--carry-from`) to be settled in
   that repository's plan.
3. **The `adhoc` kind** (checkpoint design open item 2) would give the split a
   checkpoint of its own.
4. **Recovery** (`study-setup --recover`) restores a clone whose tags now
   include `corrected-*`. Check that recovery ignores unknown tag families,
   or teach it this one.
5. **Correcting a correction** is refused. Record the right checkpoint again
   with `study_checkpoint()` and say so in its note. Revisit only if it comes
   up in practice.
6. **Closures and reopenings** are out of scope. A closure's details are
   corrected in ST by the audited `PATCH`, and its outcome by reopening and
   closing again (API spec §7). Neither has a git-side correction today. That
   is acceptable while `closed-*` tags are read only for state.

## 11. Tests

Core, testthat edition 3, with a local bare repository as the remote, as in
§8.1 of the checkpoint design. Tests needing git skip without it.

| Area | Asserted |
|---|---|
| Void route | A pushed checkpoint, corrected: `corrected-1` is on the original commit; the original tag is unchanged on the remote; `corrected_by` is set; after push the remote has `corrected-1`; no force push was used (the bare repo has `receive.denyNonFastForwards` and `receive.denyDeletes` set). |
| Reuse replacement | Wrong kind, `snapshot = "reuse"`: the new tag names the same commit; there is no new commit on `main`; `supersedes` is set; a replacement with no change errors. |
| New snapshot | `snapshot = "new"`: a new commit whose `CHECKPOINT.yml` carries `supersedes`; `occurred_at` is the given or original date. |
| Void only | `action = "void"`: a correction with `replaced_by: null`, and no replacement entry. |
| Withdraw route | Undelivered, remote lacks the commit: routes to withdrawal; no `corrected-*` tag; a replacement is recorded with `supersedes`; after a later push the withdrawn commit is not on the remote. |
| Withdraw route, default call | `study_checkpoint_correct(id, reason, kind = ...)` with the default `snapshot = "reuse"` on an undelivered entry: the replacement's commit is on `main`, is not the withdrawn commit and does not descend from it; its tree equals the withdrawn tree apart from `CHECKPOINT.yml`; after a push the remote holds the replacement and not the withdrawn commit. A crash forced after the withdrawal leaves the replacement `abandoned`. |
| Partial delivery | Git delivered, ST pending: void route; the original's and the correction's `delivery.st` are `withdrawn`; the replacement's is `pending`. |
| Commit on remote, tag not | Void route, not withdraw. |
| Unreachable remote | An undelivered entry stops with no write; a delivered one corrects locally and stays `git: pending`. |
| Refusals | Closure, reopening, correction, `abandoned`, `withdrawn` and already-corrected entries each error before any write; `moved_to` with `kind` errors. |
| Atomicity | Crashes forced after the log append, and after the tag before the log update, reconcile to `abandoned` (the replacement with them) or `committed`, respectively. |
| Carry | `study_checkpoint_carry()` errors unless the origin entry was corrected with `moved_to` equal to this ST; it records `carried_from` in the log, `CHECKPOINT.yml` and the tag message; carrying the same `id` twice errors; the origin's log is unchanged and was not locked. |
| Withdraw of a reused replacement | Deletes its tag only; the shared commit stays on `main`. |
| Divergence | An unpushed original corrected, then replayed: the `corrected-1` tag moves with it; a `corrected-1` clash between copies renumbers. |
| Unverified identity | Correction and replacement commit locally and are not pushed. |
| `study_status()` | `corrected` and `moved to` counts; voided originals are not in `recorded`; a pending correction counts in `not pushed`. |
| Folder split | Fixture: one study with checkpoints of two kinds, remote set. Steps 2 to 5 of section 8 run as written. A's clone continues with the same remote and history; B has its own repository and a carried checkpoint per moved entry; A's next snapshot no longer holds B's files. |

Institution (qhsprograms): an outbox fixture with a correction, a voided
original never posted, and a carried replacement. The stub writer receives the
correction and the replacement with exactly the posted fields (section 5).
It never receives the skipped original, and never receives `git_commit`,
`tag` or `corrected_by` on a correction.
