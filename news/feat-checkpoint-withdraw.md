* New `study_checkpoint_withdraw()` stops a checkpoint recorded in the wrong
  study from being delivered. The outbox entry is kept and marked
  `state: withdrawn` with the reason and time, its local tag is deleted, and
  its snapshot commit is taken off the checkpoint repository's `main`, so it
  never reaches the remote; later commits are replayed with their tags. A
  checkpoint already delivered to git or StudyTracker, or whose commit the
  remote already holds, cannot be withdrawn. `study_status()` counts
  withdrawn entries apart, never as pending.
