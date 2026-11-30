#!/usr/bin/env bash
# Build contract: the build image builds Python applications, the way the
# README shows it.
#
# Two child images walk the two examples of the README end to end: the first
# installs a package of requirements.txt with pip and copies it into the
# mwaeckerlin/python runtime base; the second also installs an Alpine package
# as root, collects it with $ADD_MODULES and copies /tmp/root. Each final
# image runs a script that imports what was installed.
#
# Usage: tests/build-contract.sh IMAGE

set -uo pipefail

IMAGE="${1:?usage: tests/build-contract.sh IMAGE}"
CHILD="${IMAGE%%:*}-build-contract-child"
CONTEXT=$(mktemp -d)
trap 'rm -rf "${CONTEXT}"; docker image rm -f "${CHILD}-pip" "${CHILD}-modules" > /dev/null 2>&1' EXIT

PASS=0
FAIL=0
declare -a FAILED_NAMES

_pass() { PASS=$((PASS + 1)); echo "  PASS  $1"; }
_fail() { FAIL=$((FAIL + 1)); FAILED_NAMES+=("$1"); echo "  FAIL  $1: $2"; }

_child() {
    local name="$1" dockerfile="$2" expected="$3"
    local build out
    if build=$(docker build --quiet -t "${CHILD}-${name}" -f "${CONTEXT}/${dockerfile}" "${CONTEXT}" 2>&1); then
        out=$(docker run --rm --pull=never "${CHILD}-${name}" 2>&1)
        if [[ "${out}" == "${expected}" ]]; then
            _pass "readme_${name}_example_runs_on_runtime_base"
        else
            _fail "readme_${name}_example_runs_on_runtime_base" "${out}"
        fi
    else
        _fail "readme_${name}_example_runs_on_runtime_base" "child image does not build: ${build}"
    fi
}

echo "==> Build contract: Python build image"

if ! docker image inspect "${IMAGE}" > /dev/null 2>&1; then
    _fail "${IMAGE}_image_exists" "image not built — run 'npm run build' first"
else
    printf 'six\n' > "${CONTEXT}/requirements.txt"
    printf 'import six\nprint("pip", six.PY3)\n' > "${CONTEXT}/main.py"
    printf 'import six, yaml\nprint("modules", six.PY3, yaml.safe_load("a: 42")["a"])\n' > "${CONTEXT}/modules.py"

    cat > "${CONTEXT}/Dockerfile.pip" <<EOF
FROM ${IMAGE} AS build
ADD requirements.txt /app/requirements.txt
RUN pip install -r requirements.txt
ADD main.py /app/main.py

FROM mwaeckerlin/python
COPY --from=build /app /app
COPY --from=build /home/\${BUILD_USER}/.local/lib /home/\${RUN_USER}/.local/lib
EOF
    _child pip Dockerfile.pip "pip True"

    cat > "${CONTEXT}/Dockerfile.modules" <<EOF
FROM ${IMAGE} AS build
USER root
RUN \$PKG_INSTALL py3-yaml
RUN sh -c "\$ADD_MODULES"
USER \$BUILD_USER
ADD requirements.txt /app/requirements.txt
RUN pip install -r requirements.txt
ADD modules.py /app/main.py

FROM mwaeckerlin/python
COPY --from=build /tmp/root /
COPY --from=build /app /app
COPY --from=build /home/\${BUILD_USER}/.local/lib /home/\${RUN_USER}/.local/lib
EOF
    _child modules Dockerfile.modules "modules True 42"
fi

echo ""
echo "==> Build contract results: ${PASS} passed, ${FAIL} failed"
if [[ ${FAIL} -gt 0 ]]; then
    echo "==> Failed contracts: ${FAILED_NAMES[*]}"
    exit 1
fi
