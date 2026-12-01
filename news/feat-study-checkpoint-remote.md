* New `study_checkpoint_remote()` records a study's checkpoint remote in
  `_study.yml`, keeping its other keys. The institution layer calls it after
  creating the study's `CORR_STUDIES` repository.
