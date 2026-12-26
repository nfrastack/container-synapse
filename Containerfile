# SPDX-FileCopyrightText: © 2026 Nfrastack <code@nfrastack.com>
#
# SPDX-License-Identifier: MIT

ARG \
    BASE_IMAGE

FROM ${BASE_IMAGE}

LABEL \
        org.opencontainers.image.title="Synapse" \
        org.opencontainers.image.description="Matrix Homeserver" \
        org.opencontainers.image.url="https://hub.docker.com/r/nfrastack/synapse" \
        org.opencontainers.image.documentation="https://github.com/nfrastack/container-synapse/blob/main/README.md" \
        org.opencontainers.image.source="https://github.com/nfrastack/container-synapse.git" \
        org.opencontainers.image.authors="Nfrastack <code@nfrastack.com>" \
        org.opencontainers.image.vendor="Nfrastack <https://www.nfrastack.com>" \
        org.opencontainers.image.licenses="MIT"

ARG \
    SYNAPSE_VERSION="v1.167.1" \
    PROVIDER_LDAP_VERSION="v0.4.0" \
    PROVIDER_SHARED_SECRET_VERSION="2.0.3" \
    SYNAPSE_REPO_URL="https://github.com/element-hq/synapse" \
    PROVIDER_LDAP_REPO_URL="https://github.com/matrix-org/matrix-synapse-ldap3" \
    PROVIDER_SHARED_SECRET_REPO_URL="https://github.com/devture/matrix-synapse-shared-secret-auth" \
 \
    GIT_SHA
COPY CHANGELOG.md /usr/src/container/CHANGELOG.md
COPY LICENSE /usr/src/container/LICENSE
COPY README.md /usr/src/container/README.md

ENV \
    CONTAINER_ENABLE_SCHEDULING=TRUE \
    CONTAINER_ENABLE_LOGROTATE=TRUE \
    IMAGE_NAME="nfrastack/synapse" \
    IMAGE_REPO_URL="https://github.com/nfrastack/container-synapse/"

RUN echo "" && \
    set -a && \
    eval "$(nfx info)" && \
    SYNAPSE_BUILD_DEPS_ALPINE=" \
                                    g++ \
                                    py3-gpep517 \
                                    py3-installer \
                                    py3-poetry-core \
                                    py3-pip \
                                    py3-setuptools-rust \
                                    py3-wheel \
                                    python3-dev \
                                    libpq-dev \
                                " \
                                && \
    \
    SYNAPSE_RUN_DEPS_ALPINE=" \
                                inotify-tools \
                                libpq \
                                postgresql-client \
                                python3 \
                                py3-asn1 \
                                py3-asn1-modules \
                                py3-attrs \
                                py3-boto3 \
                                py3-botocore \
                                py3-bcrypt \
                                py3-bleach \
                                py3-canonicaljson \
                                py3-daemonize \
                                py3-eliot \
                                py3-frozendict \
                                py3-humanize \
                                py3-idna \
                                py3-ijson \
                                py3-jinja2 \
                                py3-jsonschema \
                                py3-jwt \
                                py3-ldap3 \
                                py3-lxml \
                                py3-maturin \
                                py3-matrix-common \
                                py3-msgpack \
                                py3-netaddr \
                                py3-openssl \
                                py3-phonenumbers \
                                py3-pillow \
                                py3-prometheus-client \
                                py3-psycopg2 \
                                py3-pydantic \
                                py3-pymacaroons \
                                py3-pynacl \
                                py3-service_identity \
                                py3-setuptools-rust \
                                py3-signedjson \
                                py3-sortedcontainers \
                                py3-treq \
                                py3-tqdm \
                                py3-twisted \
                                py3-typing-extensions \
                                py3-yaml \
                                sed \
                                sqlite \
                            " \
                            && \

    SYNAPSE_BUILD_DEPS_DEBIAN="" && \
    SYNAPSE_RUN_DEPS_DEBIAN="" && \
    nfx build log image && \
    nfx user add --uid 8008 --gid 8008 --group synapse --home /dev/null --shell /sbin/nologin synapse && \
    nfx package update && \
    nfx package upgrade && \
    nfx package install \
                        SYNAPSE_BUILD_DEPS \
                        SYNAPSE_RUN_DEPS \
                    && \
    nfx build repo clone "${SYNAPSE_REPO_URL}" "${SYNAPSE_VERSION}" && \
    cd /usr/src/synapse && \
    gpep517 build-wheel \
		                --wheel-dir dist \
                        --output-fd 1 \
                        && \
    pip install \
                --break-system-packages \
                --root-user-action ignore \
                --upgrade dist/*.whl && \
    pip install \
                --break-system-packages \
                --root-user-action ignore \
                --upgrade "txredisapi>=1.4.12,<1.6.0" "hiredis>=0.3" "beautifulsoup4>=4.13.0" && \
    mkdir -p \
            /container/data/synapse \
            /var/run/synapse \
            && \
    echo "${SYNAPSE_VERSION}" > /var/run/synapse/version && \
    cp -R /usr/src/synapse/synapse/res/* /container/data/synapse && \
    chown -R synapse:synapse \
                                /container/data/synapse \
                                /var/run/synapse \
                                && \
    nfx build log add "Synapse" "${SYNAPSE_VERSION}" "${SYNAPSE_REPO_URL}" && \
    nfx build repo clone "${PROVIDER_LDAP_REPO_URL}" "${PROVIDER_LDAP_VERSION}" && \
    cd /usr/src/matrix_synapse_ldap3 && \
    gpep517 build-wheel \
		                --wheel-dir dist \
                        --output-fd 1 \
                        && \
    pip install --break-system-packages --upgrade dist/*.whl && \
    nfx build log add "Synapse LDAP Authentication Provider" "${PROVIDER_LDAP_VERSION}" "${PROVIDER_LDAP_REPO_URL}" && \
    nfx build repo clone "${PROVIDER_SHARED_SECRET_REPO_URL}" "${PROVIDER_SHARED_SECRET_VERSION}" && \
    cd /usr/src/matrix_synapse_shared_secret_auth && \
    cp -R shared_secret_authenticator.py /usr/lib/python*/ && \
    nfx build log add "Synapse Shared Secret provider" "${PROVIDER_SHARED_SECRET_VERSION}" "${PROVIDER_SHARED_SECRET_REPO_URL}" && \
    \
    nfx package remove \
                    SYNAPSE_BUILD_DEPS \
                    && \
    nfx package cleanup && \
    nfx build sbom snapshot

COPY rootfs /

