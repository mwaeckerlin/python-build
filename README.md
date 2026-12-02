# Python build environment

**Install Python dependencies before copying them into a shell-free runtime.**

`mwaeckerlin/python-build` supplies Python, pip and the toolchain inherited from `mwaeckerlin/build`. It runs build commands as `coder` in `/app`. Use it in build stages and [mwaeckerlin/python](https://github.com/mwaeckerlin/python) for the final production stage.

## Image authors

This is a **build-only image**. The production runtime contains Python and its libraries, with no shell, package manager or pip.

### Pip dependencies

Install the dependencies before adding the sources, then copy the application and the installed modules into the runtime:

```Dockerfile
FROM mwaeckerlin/python-build AS build
ADD requirements.txt /app/requirements.txt
RUN pip install -r requirements.txt
ADD . /app

FROM mwaeckerlin/python
COPY --from=build /app /app
COPY --from=build /home/${BUILD_USER}/.local/lib /home/${RUN_USER}/.local/lib
```

`pip` installs into `~/.local/lib` of the build user. Alpine marks its Python as externally managed (PEP 668), so the image sets `PIP_BREAK_SYSTEM_PACKAGES=1`; without it, pip refuses every install.

### Alpine dependencies

For additional Python packages from Alpine, install them in the build stage and run `sh -c "$ADD_MODULES"`. This helper copies the Python libraries and their shared dependencies into `/tmp/root`, which the final stage imports:

```Dockerfile
FROM mwaeckerlin/python-build AS build
USER root
RUN $PKG_INSTALL py3-pandas py3-yaml
RUN sh -c "$ADD_MODULES"
USER $BUILD_USER
ADD requirements.txt /app/requirements.txt
RUN pip install -r requirements.txt
ADD . /app

FROM mwaeckerlin/python
COPY --from=build /tmp/root /
COPY --from=build /app /app
COPY --from=build /home/${BUILD_USER}/.local/lib /home/${RUN_USER}/.local/lib
```

## Development

```sh
npm run build
npm test
```

`npm test` does not build the image itself; it tests the image of the last `npm run build`. It checks the documentation, the pipeline contract, the interpreter, installer, build user, writable `/app` and packaging helper. Its build contract builds both examples and runs them on `mwaeckerlin/python`. [FEATURES.md](FEATURES.md) lists the supported behaviour, [TESTS.md](TESTS.md) maps it to tests, and [ARCHITECTURE.md](ARCHITECTURE.md) describes the build stages.
