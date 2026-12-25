* The shared provenance record's conformance check accepts an `rng_kind` of three or more elements. It stores
  `RNGkind()`, which R-devel extends to four, so every record written on R-devel failed the check, and its tests compared
  with a length of 3.
* Test-only. The two `job_files()` tests that need a file name that is not valid UTF-8 skip on Windows. Windows stops with
  "file name conversion problem" instead of refusing the name, so the capability check that skips them on macOS did not
  catch it.
