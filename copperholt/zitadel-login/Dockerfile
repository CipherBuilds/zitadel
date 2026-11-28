# syntax=docker/dockerfile:1.7
# Rebuild the exact deployed Zitadel Login revision with current fixed runtime
# dependencies. Remove this wrapper once the official image includes the same
# or newer patched dependency floors.
FROM node@sha256:116b800c3754b440ee0aa3ed2f20f5bf3d99a554bfd9adeea09ea8017f6e85f5 AS builder

ARG ZITADEL_REVISION=59827a8ec6dd0c23acbba5d0ebdf41fdc857d66c
ENV NEXT_TELEMETRY_DISABLED="1" \
    NX_NO_CLOUD="true" \
    NX_DAEMON="false"
WORKDIR /src

# ZITADEL-UP01/UP02 (v4.20.4 and v4.20.5, 19 Nov 2026): upstream's lockfile now carries every runtime floor this wrapper used to
# override (tar 7.5.22, brace-expansion 5.0.12, propagator-jaeger 2.12.0, grpc-js 1.14.6, next 16.4.3,
# protobufjs 7.6.5, sharp 0.35.5), so the install is the upstream frozen lockfile with no override. The upstream
# tests build and pass unmodified, so the former login-test-contracts.patch is retired. src/lib/server/api.test.ts makes
# its RSA fixture with the openssl CLI, so the builder stage (never the runtime image) carries it.
RUN apk add --no-cache --upgrade git openssl
RUN git clone --filter=blob:none https://github.com/zitadel/zitadel.git . \
    && git checkout "${ZITADEL_REVISION}"
RUN --mount=type=cache,id=zitadel-login-pnpm-store,target=/root/.local/share/pnpm/store \
    corepack enable \
    && pnpm install --frozen-lockfile
# Every sign-in host cookie the login sets is Secure, HttpOnly and SameSite=Lax
# (QA-AUTH-STORAGE found fingerprintId and NEXT_LOCALE without Secure), and
# fingerprintId lasts 30 days instead of upstream's one year (Compliance, 8 Nov
# 2026, data minimisation). Upstream has no setting for these flags or for the
# fingerprintId lifetime, so the exact audited files are patched and the
# regression scan below pins them. From v4.20.4 upstream sets Secure (production)
# and SameSite=Lax on its own browser cookies; NEXT_LOCALE still lacks both, and
# fingerprintId and bindingId share setBrowserCookie's one-year default.
COPY login-cookie-flags.patch login-cookie-flags.before.sha256 login-cookie-flags.after.sha256 /opt/copperholt-login-cookies/
COPY copperholt-cookie-flags.test.ts /src/apps/login/src/lib/copperholt-cookie-flags.test.ts
RUN sha256sum -c /opt/copperholt-login-cookies/login-cookie-flags.before.sha256 \
    && git apply --check --whitespace=error-all /opt/copperholt-login-cookies/login-cookie-flags.patch \
    && git apply --whitespace=error-all /opt/copperholt-login-cookies/login-cookie-flags.patch \
    && sha256sum -c /opt/copperholt-login-cookies/login-cookie-flags.after.sha256 \
    && rm -r /opt/copperholt-login-cookies
# AGPL-3.0 section 13 source offer (LIC-FIX01; LIC-NOTICE-MOVE01, Pieter's
# decision of 24 Nov 2026): every page the login serves (the (login) layout, its
# loading fallback and the global error page) shows a small "Source code" footer
# link to the published fork; the notice itself is in our Terms of Service. The
# regression test below pins the link, that no offer sentence is shown and that
# every root layout renders it.
COPY login-source-offer.patch login-source-offer.before.sha256 login-source-offer.after.sha256 /opt/copperholt-login-source-offer/
COPY copperholt-source-offer.test.tsx /src/apps/login/src/components/copperholt-source-offer.test.tsx
RUN sha256sum -c /opt/copperholt-login-source-offer/login-source-offer.before.sha256 \
    && git apply --check --whitespace=error-all /opt/copperholt-login-source-offer/login-source-offer.patch \
    && git apply --whitespace=error-all /opt/copperholt-login-source-offer/login-source-offer.patch \
    && sha256sum -c /opt/copperholt-login-source-offer/login-source-offer.after.sha256 \
    && rm -r /opt/copperholt-login-source-offer
RUN pnpm nx run --nxBail @zitadel/login:build
COPY summarize-login-tests.cjs /opt/copperholt-login-tests/summarize-login-tests.cjs
RUN --network=none pnpm --dir apps/login exec vitest run --maxWorkers=2 \
      src/app/ready/route.test.ts \
      src/components/change-password-form.test.tsx \
      src/components/copperholt-source-offer.test.tsx \
      src/components/set-password-form.test.tsx \
      src/components/set-register-password-form.test.tsx \
      src/lib/actions/loginname.test.ts \
      src/lib/actions/oidc.test.ts \
      src/lib/actions/password.test.ts \
      src/lib/actions/session.test.ts \
      src/lib/actions/verify.test.ts \
      src/lib/copperholt-cookie-flags.test.ts \
      src/lib/server/api.test.ts \
      src/lib/server/cookies.test.ts \
      src/lib/server/device-code-check.test.ts \
      src/lib/server/fingerprint.test.ts \
      src/lib/server/oidc.test.ts \
      src/lib/server/session.test.ts \
      src/lib/server/verification-check.test.ts \
      src/lib/server/verify-helper.test.ts \
      --reporter=json --outputFile=/opt/copperholt-login-tests/login-tests.json > /opt/copperholt-login-tests/login-tests.log 2>&1; \
    test_status=$?; \
    node /opt/copperholt-login-tests/summarize-login-tests.cjs && test "$test_status" -eq 0 \
    && rm /opt/copperholt-login-tests/login-tests.json /opt/copperholt-login-tests/login-tests.log /opt/copperholt-login-tests/summarize-login-tests.cjs

FROM node@sha256:116b800c3754b440ee0aa3ed2f20f5bf3d99a554bfd9adeea09ea8017f6e85f5
WORKDIR /app
# Packages follow the digest-pinned base's archive: named packages are upgraded with apk add --no-cache --upgrade, never pinned to exact versions (P1-01, 26 Nov 2026).
RUN apk add --no-cache --upgrade zlib libcrypto3 libssl3 \
    && addgroup --system --gid 1001 nodejs \
    && adduser --system --uid 1001 --ingroup nodejs nextjs \
    && mkdir -p /.env-file \
    && touch /.env-file/.env \
    && chown -R nextjs:nodejs /.env-file \
    && rm -rf /usr/local/lib/node_modules/npm /usr/local/lib/node_modules/corepack \
    && rm -f /usr/local/bin/npm /usr/local/bin/npx /usr/local/bin/corepack \
             /usr/local/bin/pnpm /usr/local/bin/pnpx
COPY --from=builder --chown=nextjs:nodejs /src/apps/login/.next/standalone ./
# ZITADEL-COOKIE-SECRET01: upstream reads ZITADEL_SESSION_COOKIE_SECRET only from the environment, so this root-owned
# wrapper reads it from the mounted Swarm secret file and then runs upstream's entrypoint unchanged. No value is
# baked in; the wrapper fails closed without the file outside local development and never prints the value.
COPY --chmod=0555 copperholt-login-entrypoint.sh /usr/local/bin/copperholt-login-entrypoint.sh
USER nextjs
ENV HOSTNAME="::" \
    PORT="3000" \
    NODE_ENV="production" \
    NEXT_TELEMETRY_DISABLED="1" \
    NODE_OPTIONS="--use-openssl-ca --require /app/load-ssl-cert-dir.cjs" \
    SSL_CERT_FILE="/etc/ssl/certs/ca-certificates.crt" \
    ZITADEL_TLS_ENABLED="false" \
    OTEL_SERVICE_NAME="zitadel-login" \
    OTEL_EXPORTER_OTLP_PROTOCOL="http/protobuf"
HEALTHCHECK --interval=30s --timeout=10s --start-period=5s --retries=3 \
    CMD ["/usr/local/bin/node", "/app/healthcheck.mjs", "/ui/v2/login/ready"]
ENTRYPOINT ["/usr/local/bin/copperholt-login-entrypoint.sh", "/app/entrypoint.sh", "node", "apps/login/server.js"]
