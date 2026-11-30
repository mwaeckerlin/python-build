# Docker Image to Build Python Software

Use this image to build your python packages, use [mwaeckerlin/python](https://github.com/mwaeckerlin/python) for the final build stage. That image has no shell and nothing you don't need. This image is build-only and never the final stage of a production image.

All features are listed in [FEATURES.md](FEATURES.md), all tests in [TESTS.md](TESTS.md), the architecture in [ARCHITECTURE.md](ARCHITECTURE.md). `npm test` runs the docs contract (every feature has a test, no skipped tests), the config contract (interpreter, installer, unprivileged build user, writable `/app`, packaging helper) and the build contract, which builds both examples below and runs them on `mwaeckerlin/python`.

Simple example:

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

If you need to install more python packages from Alpine, then add them in the build step, run `sh -c "$ADD_MODULES"` to copy the required files to `/tmp/root`, then copy `/tmp/root` in the final stage.

In that case, your `Dockerfile` may look like this:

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
