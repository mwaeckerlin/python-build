# Architecture of mwaeckerlin/python-build

- **Reader:** maintainers of this repository and authors of Python images whose build stage uses it
- **Content:** the build-only Python image with its packaging helper, as built

## 1. Introduction and Goals

### 1.1 Requirements Overview

A Python image author starts a build stage with `FROM mwaeckerlin/python-build`, copies `requirements.txt` and installs its dependencies with pip into the build user's `~/.local/lib`. Additional packages from the [base distribution](#base-distribution) are installed as root. `sh -c "$ADD_MODULES"` then collects the Python runtime and native libraries into `/tmp/root`. The final stage on `mwaeckerlin/python` receives the application and installed dependencies. This build-only image is published for amd64 and arm64 on the [image registry](#image-registry). [FEATURES.md](FEATURES.md) lists the supported behaviour.

### 1.2 Quality Goals

1. **pip works:** an install from `requirements.txt` succeeds as the build user.
2. **Complete final stage:** what the helper collects is enough for the final stage to import the packages.
3. **Unprivileged build:** the build runs as `coder` in `/app`.

### 1.3 Stakeholders

- **Image author:** builds his application in a stage on this image.

## 2. Architecture Constraints

### 2.1 Technical Constraints

- The parent is `mwaeckerlin/build`, which brings `python3`, `py3-pip` and the compile toolchain from the [base distribution](#base-distribution), the user `coder` and the work directory `/app`.
- The [base distribution](#base-distribution) marks its Python as externally managed (PEP 668), and pip then refuses every install.
- The image is never the final stage of a production image.

### 2.2 Organisational Constraints

- The image is built and published by the reusable workflow of `mwaeckerlin/scratch` on the [CI service](#ci-service).

## 3. Context and Scope

### 3.1 Business Context

Application images select this build environment with `FROM`. Their sources and dependency manifests remain in their own repositories.

### 3.2 Technical Context

A child build installs packages from the [Python package index](#python-package-index) with pip and from the package archive of the [base distribution](#base-distribution) with `$PKG_INSTALL`.

## 4. Solution Strategy

The image adds two variables to its parent: `PIP_BREAK_SYSTEM_PACKAGES=1`, so pip falls back to the user installation of `coder`, and `ADD_MODULES`, a shell loop that copies `/usr/lib/python*` and every library `ldd` names for a `.so` file below it into `/tmp/root`, with their directories.

## 5. Building Block View

### 5.1 Whitebox Overall System

![Building blocks](building-blocks.svg)

<details>
<summary>PlantUML source</summary>

```plantuml
@startuml building-blocks
left to right direction
package "mwaeckerlin" {
  [mwaeckerlin/build] as parent
  package "Image mwaeckerlin/python-build" {
    [PIP_BREAK_SYSTEM_PACKAGES] as pipenv
    [ADD_MODULES] as helper
  }
  [mwaeckerlin/python] as runtime
}
package "Python package index" [[#python-package-index]] {
  [packages of requirements.txt] as pypi
}
package "Base distribution" [[#base-distribution]] {
  [packages py3-*] as apk
}
parent --> pipenv : FROM
pypi --> pipenv : pip install into ~/.local/lib
apk --> helper : $PKG_INSTALL
helper --> runtime : /tmp/root
pipenv --> runtime : ~/.local/lib
@enduml
```

</details>

### 5.2 Variables

| Variable | Value | Effect |
| --- | --- | --- |
| `CONTAINERNAME` | `build/python` | the name in the prompt |
| `PIP_BREAK_SYSTEM_PACKAGES` | `1` | pip installs despite the mark of PEP 668, into `~/.local/lib` of `coder` |
| `ADD_MODULES` | a shell loop | `sh -c "$ADD_MODULES"` copies `/usr/lib/python*` and the libraries its `.so` files load into `/tmp/root` |

## 6. Runtime View

### 6.1 Build of a Child Image

1. The build stage runs as `coder`: `pip install -r requirements.txt` writes to `/home/coder/.local/lib`.
2. Optionally, as `root`: `$PKG_INSTALL py3-yaml`, then `sh -c "$ADD_MODULES"` fills `/tmp/root`.
3. The final stage on `mwaeckerlin/python` copies `/tmp/root` to `/`, `/app` to `/app` and `/home/${BUILD_USER}/.local/lib` to `/home/${RUN_USER}/.local/lib`; `python` finds the packages in the user site of `somebody`.

## 7. Deployment View

### 7.1 Publishing Infrastructure

Architecture tags include the GitHub run ID: `latest-run<run-id>-amd64` and `latest-run<run-id>-arm64`. Other image variants use the same pattern. These staging tags remain in the registry after publication; the published runtime tags keep their existing names.

![Deployment](deployment.svg)

<details>
<summary>PlantUML source</summary>

```plantuml
@startuml deployment
left to right direction
node "CI service" [[#ci-service]] {
  node "runner ubuntu-24.04" as amd
  node "runner ubuntu-24.04-arm" as arm
  node "runner deploy" as join
}
node "Image registry" [[#image-registry]] {
  artifact "latest-run<run-id>-amd64" as ta
  artifact "latest-run<run-id>-arm64" as tr
  artifact "latest, YYYYMMDD, version" as all
}
amd --> ta : push
arm --> tr : push
join --> all : join architectures
@enduml
```

</details>

Each runner builds the image natively, runs `npm test`, which builds both README examples, and pushes its architecture tag; the deploy job joins both under every tag once both are green.

## 8. Cross-cutting Concepts

### 8.1 User Installation

The packages of pip live in the home of the build user and move to the home of the run user in the final stage, so no file of the system Python changes and the final stage needs no pip.

## 9. Architecture Decisions

### 9.1 PEP 668 Override

The README examples copy `~/.local/lib`; the variable keeps that path working. A virtual environment would need another path in every final stage.

## 10. Quality Requirements

### 10.1 Quality Scenarios

| Scenario | Measure |
| --- | --- |
| A build stage installs `requirements.txt` | `tests/build-contract.sh`: the first README example imports `six` on `mwaeckerlin/python` |
| A build stage needs a package of the [base distribution](#base-distribution) | `tests/build-contract.sh`: the second README example imports `yaml` and parses YAML on `mwaeckerlin/python` |
| The tools are there | `tests/config-contract.sh`: `python3` and `pip` run, the user is not root, `/app` is the writable work directory |
| The helper collects | `tests/config-contract.sh`: `sh -c "$ADD_MODULES"` fills `/tmp/root/usr/lib` |

## 11. Risks and Technical Debt

### 11.1 System Packages

`PIP_BREAK_SYSTEM_PACKAGES` also lets a `pip install` as root write into the system Python of the build stage; the README examples run pip as `coder`, where it falls back to the user installation.

## 12. Glossary

### 12.1 Terms

| Term | Definition |
| --- | --- |
| <a id="user-installation"></a>User installation | the packages pip writes to `~/.local/lib` of the user who runs it |
| <a id="build-stage"></a>Build stage | a `FROM` of a multi-stage Dockerfile whose result is not published, only copied from |

### 12.2 External Functions

| Logical designation | Description | Company in the UK | Company in Switzerland |
| --- | --- | --- | --- |
| <a id="python-package-index"></a>Python package index | serves the packages pip installs, PyPI | Python Software Foundation (USA) | Python Software Foundation (USA) |
| <a id="base-distribution"></a>Base distribution | Linux distribution on musl whose Python, pip and `py3-*` packages the image uses, Alpine Linux | Alpine Linux project (community) | Alpine Linux project (community) |
| <a id="image-registry"></a>Image registry | stores and serves the published images, Docker Hub | Docker, Inc. (USA) | Docker, Inc. (USA) |
| <a id="ci-service"></a>CI service | runs the workflow on native amd64 and arm64 runners, GitHub Actions | GitHub, Inc. (USA) | GitHub, Inc. (USA) |
