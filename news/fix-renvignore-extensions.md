- `study_setup()` writes a `.renvignore` that ignores outputs by extension
  (reports, figures, saved estimates and data, current and SAS-era formats,
  each in lower and upper case, since renv matches case-sensitively), plus a
  job's run records, `.quarto/`, `.Rproj.user/` and `_archive/`, instead of
  ignoring whole folders. The folder lines hid the jobs that templates scaffold
  into `datasets/`, `graphs/` and `documents/` (`bd`, `hp`, `hs`, `lp-mirror`,
  `ar`) from renv, so a package only those jobs used never reached an
  implicit-mode `renv.lock`. Run on an existing study, `study_setup()` now
  removes those retired folder lines, however they are spaced or slashed, keeps
  the file's mode, and reports the lines in the result's `"renvignore_removed"`
  attribute; every other line is kept.
