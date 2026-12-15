* `study_setup()` called directly with `renv = TRUE` (the default) now hands
  the same call over to `hvtiR::setup()`, which installs hvtiR and the family
  packages into the study's renv library and records them in `renv.lock`.
  Called directly before, it set renv up in explicit mode with nothing
  declared, so the lockfile held renv alone. With hvtiR not installed it stops
  before writing anything; `renv = FALSE` is unchanged.
