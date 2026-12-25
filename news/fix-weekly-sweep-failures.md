* The shared provenance record's conformance check, which only the tests call, accepts an `rng_kind` of three or more
  elements. The record stores `RNGkind()`, which has a fourth element, `binom.kind`, from R 4.7.0 (now R-devel), so the
  check and its tests failed on every record captured there. No record was refused at run time.
* Test-only. The two `job_files()` tests that need a file name that is not valid UTF-8 skip on Windows, where R stops on
  such a name with "file name conversion problem" before the file system sees it.
