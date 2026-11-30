FROM mwaeckerlin/build

# /app (owned by the build user), USER and WORKDIR are inherited from
# mwaeckerlin/build — recreating /app here aborted the build ("File exists")
ENV CONTAINERNAME="build/python"
# Alpine marks its Python as externally managed (PEP 668); pip then refuses
# every install, also the user installation the build user falls back to
ENV PIP_BREAK_SYSTEM_PACKAGES="1"
ENV ADD_MODULES='for file in /usr/lib/python*  $(for f in $(find /usr/lib/python* -name '"'"'*.so*'"'"'); do ldd $f; done 2> /dev/null | sed -n '"'"'s,.* \([^ ]*/lib/[^ ]*\) .*,\1,p'"'"' | sort | uniq); do path=${file%/*}; test -d /tmp/root/$path || mkdir -p /tmp/root/$path; cp -La $file /tmp/root/$file; done'
