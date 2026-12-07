- `study_setup()` writes a `.renvignore` that ignores outputs by extension
  (`*.html`, `*.png`, `*.pdf`, `*.rds`, `*.csv`, `*.json`, `*.sas7bdat`, run
  records and more, plus `.quarto/`, `.Rproj.user/` and `_archive/`) instead of
  ignoring whole folders. The folder lines hid the jobs that templates scaffold
  into `datasets/`, `graphs/` and `documents/` (`bd`, `hp`, `hs`, `lp-mirror`,
  `ar`) from renv, so a package only those jobs used never reached an
  implicit-mode `renv.lock`. Run on an existing study, `study_setup()` now
  removes those retired folder lines and reports them in the result's
  `"renvignore_removed"` attribute; every other line is kept.
