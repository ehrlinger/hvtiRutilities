# Record a study's checkpoint remote

Writes `checkpoint: remote:` in the study's `_study.yml`, the URL that
[`study_checkpoint_push()`](https://ehrlinger.github.io/hvtiRutilities/reference/study_checkpoint_push.md)
delivers checkpoints to. The institution layer calls this after creating
the study's repository; it is the only writer of that key. Other keys,
including `checkpoint: include:`, are kept. `_study.yml` is rewritten,
so comments in it are not kept.

## Usage

``` r
study_checkpoint_remote(remote, root = study_root(), replace = FALSE)
```

## Arguments

- remote:

  Character(1). The repository URL. It must not carry a password; git's
  credential helper authenticates.

- root:

  Character. Study root. Defaults to the study that contains the working
  directory.

- replace:

  Logical(1). Replace a different remote already recorded. Default
  `FALSE`, which stops instead.

## Value

`TRUE`, invisibly, when `_study.yml` was written; `FALSE` when it
already named `remote`.

## See also

[`study_checkpoint_push()`](https://ehrlinger.github.io/hvtiRutilities/reference/study_checkpoint_push.md)

## Examples

``` r
# \donttest{
root <- file.path(tempdir(), "remote-example")
study_setup(root, "Remote example", 1267L, renv = FALSE)
#> Study: /tmp/Rtmp8c2bRx/remote-example
#> 
#> [x] _study.yml — study: Remote example
#> [ ] renv.lock — no renv.lock; set the study up with hvtiR::setup(study = "Remote example", study_tracker_id = 1267L, root = "/tmp/Rtmp8c2bRx/remote-example", adopt = TRUE), run with no project open, not renv::init(). Adopting deletes tp.* files: see hvtiR's "Start here" first
#> [ ] manifest.yaml — no manifest.yaml; register_data() creates it
#> [ ] dataset — no default dataset registered; run register_data()
#> [ ] provenance — no .qmd/.Rmd sources found; 0 sidecars
#> 
#> 0 .R  |  0 .qmd/.Rmd  |  0 .sas  |  0 provenance sidecars
study_checkpoint_remote("https://example.org/st-1267-remote-example",
                        root = root)
unlink(root, recursive = TRUE)
# }
```
