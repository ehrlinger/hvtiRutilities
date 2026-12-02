- `study_checkpoint_correct()` corrects a checkpoint recorded with the wrong
  kind, date, note, attributes or snapshot, or in the wrong study, after it
  has been delivered. Nothing pushed moves: a `corrected-<n>` tag is added to
  the original commit and a correction entry goes to the outbox; a
  replacement checkpoint carries `supersedes`. A checkpoint delivered nowhere
  is withdrawn instead. `study_checkpoint_carry()` records a checkpoint moved
  out of another study, with a `carried_from` pointer to the original commit.
  `study_status()` counts corrected and moved checkpoints.
