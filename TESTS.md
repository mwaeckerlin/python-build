# Tests

Register of all tests, grouped by kind and sorted by the [FEATURES.md](FEATURES.md) number each test covers. `npm test` runs everything; the guard `tests/docs-contract.sh` fails when a feature has no test entry here or when any test carries a skip/xfail marker — tests are never skipped.

## Image contract

- **F1** `tests/config-contract.sh` › python3, pip — the interpreter and installer are present and executable.
- **F1** `tests/config-contract.sh` › unprivileged_build_user — the default user is not root.
- **F1** `tests/config-contract.sh` › app_workdir_writable — `/app` exists, is the working directory and is writable by the build user (regression: recreating the inherited `/app` aborted the build with "File exists").
- **F1** `tests/build-contract.sh` › readme_pip_example_runs_on_runtime_base — the first README example: a child image installs `six` from `requirements.txt` with pip, and its final stage on `mwaeckerlin/python` copies `/app` and `~/.local/lib` and imports the package (regression: pip refused the install because Alpine marks its Python as externally managed).
- **F2** `tests/config-contract.sh` › add_modules_helper — `sh -c "$ADD_MODULES"` really populates `/tmp/root`.
- **F2** `tests/build-contract.sh` › readme_modules_example_runs_on_runtime_base — the second README example: a child image installs the Alpine package `py3-yaml` as root, collects it with `$ADD_MODULES`, installs `six` with pip, and its final stage on `mwaeckerlin/python` imports both and parses YAML with the native library.

## Workflow contract

- **F3** `tests/pipeline-contract.sh` › test_reads_built_image — no npm script named `test` or `test:*`, no pre or post script and no script they call with `npm run` builds an image, so the test step of the pipeline tests the image of its build step (regression: `npm run build` inside `test:contract` and `test:build` built the image a second time and resolved its parent images again).
- **F3** `tests/workflow-contract.sh` of `mwaeckerlin/scratch` — the reusable workflow selects exactly the images a repository publishes; this repository calls it from `.github/workflows/docker.yml`.
