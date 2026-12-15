* `study_setup()` called directly with `renv = TRUE` (the default) now hands
  the same call over to `hvtiR::setup()`, which installs hvtiR and the family
  packages into the study's renv library and records them in `renv.lock`.
  Called directly before, it set renv up in explicit mode with nothing
  declared, so the lockfile held renv alone. With hvtiR not installed it stops
  before writing anything, as it does with an hvtiR older than 1.3.8, naming
  the update command; `renv = FALSE` is unchanged. The hand-off passes
  `upgrade = FALSE` and `workspace_prefs = FALSE`, so versions `renv.lock`
  already pins do not move and RStudio preferences are left alone; call
  `hvtiR::setup()` itself to change either.

* hvtiR (>= 1.3.8) is now in Suggests, with `ehrlinger/hvtiR` in Remotes:
  the `renv = TRUE` hand-off needs it, and a `renv = FALSE` installation can
  still do without it.
