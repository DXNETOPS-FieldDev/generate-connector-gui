# Red Hat UBI 9 Python 3.11 base, pinned by digest (multi-arch index); bump deliberately.
# It ships Python 3.11, so the build needs no package manager and no RPM repositories.
FROM registry.access.redhat.com/ubi9/python-311@sha256:a0bdb55576fc5b8d6704279307817828ef027e1065533ceba133fe9516003a6c

WORKDIR /opt/app-root/src

# Dependencies are vendored in ./wheels and hash-checked against requirements.txt, so this
# step needs no network access.
COPY --chown=1001:0 requirements.txt .
COPY --chown=1001:0 wheels/ wheels/
RUN pip install --no-cache-dir --no-index --find-links wheels --require-hashes -r requirements.txt \
    && rm -rf wheels

# Explicit list (not `COPY . .`) so the vendored wheels/ are not copied back into the final image.
COPY --chown=1001:0 app.py connector_app.py ./
COPY --chown=1001:0 lib/ lib/
COPY --chown=1001:0 static/ static/
COPY --chown=1001:0 templates/ templates/

# The UBI python image already runs as non-root uid 1001 (group 0, so it also works under
# OpenShift's arbitrary-uid model). Binds 8080 (>1024) and writes nothing to the filesystem.
USER 1001

EXPOSE 8080

# Report real HTTP readiness, not just "process alive". Uses stdlib (no curl dependency);
# /connector returns 200 when the app is serving.
HEALTHCHECK --interval=30s --timeout=3s --start-period=10s --retries=3 \
  CMD python -c "import urllib.request,sys; sys.exit(0 if urllib.request.urlopen('http://localhost:8080/connector', timeout=2).status == 200 else 1)"

CMD ["gunicorn", "--bind", "0.0.0.0:8080", "--workers", "2", "--timeout", "60", "app:app"]
