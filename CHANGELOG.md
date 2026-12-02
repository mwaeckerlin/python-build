- 2026-12-01 **1.0.8**
    - `npm test` tests the image of the build and no longer builds it once more; the second build resolved the parent images again, and when one had been published in between, the pipeline built the whole image a second time

- 2026-12-01 **1.0.7**
    - Publication diagrams show the run-specific architecture tags and explain that these staging tags remain in the registry. Runtime tags keep their existing names.

- 2026-12-01 **1.0.6**
    - A push never cancels a run that a person started by hand

- 2026-12-01 **1.0.5**
    - A push cancels the running pipeline of an earlier commit of the same branch

- 2026-12-01 **1.0.4**
    - Documentation separates pip and Alpine dependencies and explains how the installed modules reach the production runtime

- 2026-11-30 **1.0.3**
    - The architecture of the image is documented, with diagrams
    - `pip install` works again in the build stage: Alpine marks its Python as externally managed, and pip refused every install of the README examples; the image now allows the user installation, and a test builds and runs both README examples on `mwaeckerlin/python`

- 2026-09-26 **1.0.2**
    - The image is published for amd64 and arm64 under one tag, built and published automatically on every change and every week

- 2026-07-28 **1.0.1**
    - The image builds again: it tried to recreate the work directory that its parent image already provides, which aborted every fresh build with "File exists"
    - Test suite added: contract checks for the interpreter, the installer, the unprivileged build user, the writable work directory and the module packaging helper
    - Feature and test registers added (FEATURES.md, TESTS.md) with an automatic guard: every feature must have a test, and no test may be skipped
