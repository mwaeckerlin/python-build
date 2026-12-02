# Bugs

## B1: The pipeline builds the image a second time

Fixed in 1.0.8. The npm scripts `test:contract` and `test:build` ran `npm run build` before their contracts. The reusable workflow builds the image in its step `build` and runs `npm test` afterwards, so the test step built the image twice more. Each build resolved the parent image again; when the parent had been published during the first build, the cache missed and the whole image was built a second time.

`npm test` now tests the image the build step built and does not build it again.

Regression: `tests/pipeline-contract.sh`, `test_reads_built_image`.
