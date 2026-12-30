ARG POSTGRES_VERSION="15"
ARG MYSQL_VERSION="latest"
ARG MARIADB_VERSION="latest"

FROM fedora:44 AS ds-base

LABEL maintainer Ascensio System SIA <support@onlyoffice.com>

ARG COMPANY_NAME=onlyoffice
ARG DS_VERSION_HASH
ENV COMPANY_NAME=$COMPANY_NAME \
    APPLICATION_NAME=$COMPANY_NAME \
    DS_VERSION_HASH=$DS_VERSION_HASH \
    NODE_ENV=production-linux \
    NODE_CONFIG_DIR=/etc/$COMPANY_NAME/documentserver \
    PKG_NATIVE_CACHE_PATH=/tmp/.cache

RUN dnf -y updateinfo list --security && \
    dnf update --security -y && \
    dnf install sudo \
                python3-pip \
                findutils \
                shadow-utils \
                procps-ng \
                tar \
                unzip \
                libaio \
                libnsl \
                nano \
                gettext \
                nginx \
                httpd-tools \
                wget -y && \
    pip3 install --no-cache-dir redis kubernetes==37.0.3 && \
    wget -O /usr/local/bin/dumb-init https://github.com/Yelp/dumb-init/releases/download/v1.2.5/dumb-init_1.2.5_$(uname -m) && \
    chmod +x /usr/local/bin/dumb-init && \
    mkdir -p /oracle/instantclient /opt/oracle /home/ds /etc/nginx/includes && \
    ORACLE_ARCH=$(uname -m | sed 's/x86_64/x64/; s/aarch64/arm64/') && \
    wget -O /oracle/basic.zip https://download.oracle.com/otn_software/linux/instantclient/2370000/instantclient-basic-linux.${ORACLE_ARCH}-23.7.0.25.01.zip && \
    unzip /oracle/basic.zip -d /oracle/instantclient && \
    mv /oracle/instantclient/instantclient_23_7 /opt/oracle/instantclient_23_7 && \
    echo /opt/oracle/instantclient_23_7 > /etc/ld.so.conf.d/oracle-instantclient.conf && \
    ldconfig && \
    rm -rf /oracle && \
    groupadd --system --gid 101 ds && \
    useradd --system -g ds --no-create-home --shell /sbin/nologin --uid 101 ds && \
    chown -R ds:ds /home/ds && \
    dnf clean all && \
    rm -rf /var/cache/dnf && \
    rm -f /var/log/*log

FROM ds-base AS ds-service
ARG TARGETARCH
ARG DS_VERSION_HASH
ARG PRODUCT_EDITION=
ARG RELEASE_VERSION
ARG PRODUCT_BASEURL=https://download.onlyoffice.com/install/documentserver/linux/onlyoffice-documentserver
ARG PRODUCT_URL=${PRODUCT_BASEURL}${PRODUCT_EDITION}${RELEASE_VERSION}.${TARGETARCH}.rpm
ENV TARGETARCH=$TARGETARCH \
    DS_VERSION_HASH=$DS_VERSION_HASH
WORKDIR /ds
# A non-public base URL comes as the product_baseurl build secret, which stays out of the image history and provenance.
RUN --mount=type=secret,id=product_baseurl \
    PRODUCT_BASEURL_SECRET=$(cat /run/secrets/product_baseurl 2>/dev/null || true) && \
    if [ -n "$PRODUCT_BASEURL_SECRET" ]; then \
        PRODUCT_URL="${PRODUCT_BASEURL_SECRET}${PRODUCT_EDITION}${RELEASE_VERSION}.${TARGETARCH}.rpm"; \
    fi && \
    dnf -y install https://download.onlyoffice.com/install/misc/linux/msttcore-fonts-installer-2.6-1.noarch.rpm && \
    PRODUCT_URL=$(echo $PRODUCT_URL | sed "s/"$TARGETARCH"/"$(uname -m)"/g") && \
    PACKAGE_NAME=$(basename "$PRODUCT_URL") && \
    wget $PRODUCT_URL && \
    rpm -ivh $PACKAGE_NAME --noscripts --nodeps && \
    mkdir -p /var/www/$COMPANY_NAME/documentserver/core-fonts/msttcore && \
    cp -vt \
        /var/www/$COMPANY_NAME/documentserver/core-fonts/msttcore \
        /usr/share/fonts/msttcore/*.ttf && \
    chmod a+r /etc/$COMPANY_NAME/documentserver*/*.json && \
    chmod a+r /etc/$COMPANY_NAME/documentserver/log4js/*.json
COPY \
    config/nginx/includes/http-common.conf \
    config/nginx/includes/http-upstream.conf \
    /etc/$COMPANY_NAME/documentserver/nginx/includes/
COPY --chown=ds:ds \
    fonts/ \
    /var/www/$COMPANY_NAME/documentserver/core-fonts/custom/
COPY --chown=ds:ds \
    plugins/ \
    /var/www/$COMPANY_NAME/documentserver/sdkjs-plugins/
COPY --chown=ds:ds \
    dictionaries/ \
    /var/www/onlyoffice/documentserver/dictionaries/
RUN documentserver-generate-allfonts true && \
    python3 /var/www/onlyoffice/documentserver/server/dictionaries/update.py && \
    documentserver-flush-cache -h $DS_VERSION_HASH -r false && \
    documentserver-pluginsmanager -r false \
    --update=\"/var/www/$COMPANY_NAME/documentserver/sdkjs-plugins/plugin-list-default.json\"

# --------------------------------------------------------------------------------
# This image contains ALL runtime components (DocService, Converter, Adminpanel and
# Proxy) and is intended to be reused by
# multiple Kubernetes Deployments
#
# Model:
#   - Select the Docs service via container args (docservice|converter|adminpanel)
#   - For the Proxy Deployment, override ONLY `command` in the
#     PodSpec to run proxy-docker-entrypoint.sh directly
# --------------------------------------------------------------------------------

FROM ds-base AS docs
ENV DOCSERVICE_HOST_PORT=localhost:8000 \
    ADMINPANEL_HOST_PORT=localhost:9000 \
    EXAMPLE_HOST_PORT=localhost:3000 \
    NGINX_ACCESS_LOG=off \
    NGINX_GZIP_PROXIED=any \
    NGINX_CLIENT_MAX_BODY_SIZE=100m \
    NGINX_WORKER_CONNECTIONS=4096 \
    NGINX_WORKER_PROCESSES=1 \
    # Default runtimeConfig location for CLI tools run via exec;
    # services get the same path from docker-entrypoint.sh
    NODE_CONFIG="{\"runtimeConfig\":{\"filePath\":\"/var/www/${COMPANY_NAME}/config/runtime.json\"}}"
COPY config/nginx/nginx.conf /etc/nginx/nginx.conf
COPY --chown=ds:ds --from=ds-service \
    /usr/bin/documentserver-generate-allfonts \
    /usr/bin/documentserver-pluginsmanager \
    /usr/bin/documentserver-admin \
    /usr/local/bin/
COPY --from=ds-service \
    /var/www/$COMPANY_NAME/documentserver/server/dictionaries/update.py \
    /var/www/$COMPANY_NAME/documentserver/server/dictionaries/update.py
COPY --from=ds-service \
    /var/www/$COMPANY_NAME/documentserver/server/tools/allfontsgen \
    /var/www/$COMPANY_NAME/documentserver/server/tools/allfontsgen
COPY --from=ds-service \
    /var/www/$COMPANY_NAME/documentserver/server/tools/allthemesgen \
    /var/www/$COMPANY_NAME/documentserver/server/tools/allthemesgen
COPY --from=ds-service \
    /var/www/$COMPANY_NAME/documentserver/server/tools/pluginsmanager \
    /var/www/$COMPANY_NAME/documentserver/server/tools/pluginsmanager
COPY --chmod=644 --from=ds-service \
    /etc/$COMPANY_NAME/documentserver/nginx/ds.conf \
    /etc/nginx/conf.d/
COPY --chmod=644 --from=ds-service \
    /etc/$COMPANY_NAME/documentserver*/nginx/includes/*.conf \
    /etc/nginx/includes/ds-cache.conf \
    /etc/nginx/includes/
COPY --chown=ds:ds --from=ds-service \
    /var/www/$COMPANY_NAME/documentserver/dictionaries \
    /var/www/$COMPANY_NAME/documentserver/dictionaries
COPY --from=ds-service \
    /etc/$COMPANY_NAME/documentserver/default.json \
    /etc/$COMPANY_NAME/documentserver/production-linux.json \
    /etc/$COMPANY_NAME/documentserver/
COPY --from=ds-service --chown=ds:ds \
    /etc/$COMPANY_NAME/documentserver/log4js/production.json \
    /etc/$COMPANY_NAME/documentserver/log4js/
COPY --chown=ds:ds --from=ds-service \
    /var/www/$COMPANY_NAME/documentserver/sdkjs-plugins \
    /var/www/$COMPANY_NAME/documentserver/sdkjs-plugins
COPY --from=ds-service \
    /var/www/$COMPANY_NAME/documentserver/core-fonts \
    /var/www/$COMPANY_NAME/documentserver/core-fonts
COPY --chown=ds:ds --from=ds-service \
    /var/www/$COMPANY_NAME/documentserver/fonts \
    /var/www/$COMPANY_NAME/documentserver/fonts
COPY --from=ds-service \
    /usr/share/fonts \
    /usr/share/fonts
COPY --chown=ds:ds --from=ds-service \
    /var/www/$COMPANY_NAME/documentserver/sdkjs \
    /var/www/$COMPANY_NAME/documentserver/sdkjs
COPY --from=ds-service \
    /var/www/$COMPANY_NAME/documentserver/server/DocService \
    /var/www/$COMPANY_NAME/documentserver/server/DocService
COPY --from=ds-service \
    /var/www/$COMPANY_NAME/documentserver/server/FileConverter \
    /var/www/$COMPANY_NAME/documentserver/server/FileConverter
COPY --from=ds-service \
    /var/www/$COMPANY_NAME/documentserver/server/AdminPanel/server \
    /var/www/$COMPANY_NAME/documentserver/server/AdminPanel/server
COPY --chown=ds:ds --from=ds-service \
    /var/www/$COMPANY_NAME/documentserver/server/AdminPanel/client \
    /client
COPY --from=ds-service \
    /var/www/$COMPANY_NAME/documentserver/server/info \
    /var/www/$COMPANY_NAME/documentserver/server/info
COPY --chown=ds:ds --from=ds-service \
    /var/www/$COMPANY_NAME/documentserver/web-apps \
    /var/www/$COMPANY_NAME/documentserver/web-apps
COPY --from=ds-service \
    /var/www/$COMPANY_NAME/documentserver/document-templates/new \
    /var/www/$COMPANY_NAME/documentserver/document-templates/new
COPY --from=ds-service \
    /var/www/$COMPANY_NAME/documentserver/document-formats \
    /var/www/$COMPANY_NAME/documentserver/document-formats
COPY --chown=ds:ds --from=ds-service \
    /var/www/$COMPANY_NAME/documentserver-example/welcome \
    /var/www/$COMPANY_NAME/documentserver-example/welcome
COPY docker-entrypoint.sh proxy-docker-entrypoint.sh /usr/local/bin/
COPY init-docker-entrypoint.sh /init/
RUN FC_BIN=/var/www/$COMPANY_NAME/documentserver/server/FileConverter/bin && \
    chown ds:ds "$FC_BIN/AllFonts.js" "$FC_BIN/font_selection.bin" "$FC_BIN/fonts.log" && \
    chmod 644 "$FC_BIN/AllFonts.js" "$FC_BIN/font_selection.bin" "$FC_BIN/fonts.log" && \
    sed 's,\(listen.\+:\)\([0-9]\+\)\(.*;\),'"\18888\3"',' \
        -i /etc/nginx/conf.d/ds.conf && \
    sed '/access_log.*/d' -i /etc/nginx/includes/ds-common.conf && \
    sed '/error_log.*/d' -i /etc/nginx/includes/ds-common.conf && \
    sed 's/\(gzip_proxied\).*/\1 $NGINX_GZIP_PROXIED;/' -i /etc/nginx/includes/ds-common.conf && \
    sed 's/#*\s*\(gzip_static\).*/\1 on;/g' -i /etc/nginx/includes/ds-docservice.conf && \
    sed -i 's/etc\/nginx/tmp\/proxy_nginx/g' /etc/nginx/nginx.conf && \
    sed -i 's/etc\/nginx/tmp\/proxy_nginx/g' /etc/nginx/conf.d/ds.conf && \
    sed -i 's/etc\/nginx/tmp\/proxy_nginx/g' /etc/nginx/includes/http-common.conf && \
    sed 's/\(X-Forwarded-For\).*/\1 example.com;/' -i /etc/nginx/includes/ds-example.conf && \
    chmod 755 /var/log/nginx && \
    ln -sf /dev/stdout /var/log/nginx/access.log && \
    ln -sf /dev/stderr /var/log/nginx/error.log && \
    mkdir -p \
        /var/lib/$COMPANY_NAME/documentserver/App_Data/cache/files \
        /var/www/$COMPANY_NAME/config \
        /var/lib/$COMPANY_NAME/documentserver/App_Data/docbuilder && \
    chown -R ds:ds /var/lib/$COMPANY_NAME/documentserver /var/www/$COMPANY_NAME/config && \
    find \
        /var/www/$COMPANY_NAME/documentserver/fonts \
        -type f ! \
        -name "*.*" \
        -exec sh -c 'gzip -cf9 $0 > $0.gz && chown ds:ds $0.gz' {} \; && \
    find \
        /var/www/$COMPANY_NAME/documentserver/sdkjs \
        /var/www/$COMPANY_NAME/documentserver/sdkjs-plugins \
        /var/www/$COMPANY_NAME/documentserver/web-apps \
        /var/www/$COMPANY_NAME/documentserver-example/welcome \
        -type f \
        \( -name '*.js' -o -name '*.json' -o -name '*.htm' -o -name '*.html' -o -name '*.css' \) \
        -exec sh -c 'gzip -cf9 $0 > $0.gz && chown ds:ds $0.gz' {} \;
VOLUME /var/lib/$COMPANY_NAME
USER ds

# --------------------------------------------------------------------
# Default entrypoint for Docs services
# Do NOT override this for DocService/Converter/Adminpanel; only provide `args`
# --------------------------------------------------------------------
ENTRYPOINT ["dumb-init", "--", "docker-entrypoint.sh"]

# --------------------------------------------------------------------
# Default execution mode for the image.
# Kubernetes `args` override this value:
#   - DocService Deployment:
#       args: ["docservice", ...]
#   - Converter Deployment:
#       args: ["converter", ...]
#   - Adminpanel Deployment:
#       args: ["adminpanel"]
#
# Proxy Deployment should override `command` instead:
#   command: ["proxy-docker-entrypoint.sh"]
#   args: [...]
# --------------------------------------------------------------------
CMD ["docservice"]

# --------------------------------------------------------------------
# Compatibility stage: proxy
#
# This stage is kept for backward compatibility
#
# No additional files or configuration are added here; the image
# is identical to `docs` except for the default execution mode
# --------------------------------------------------------------------
FROM docs AS proxy
ENTRYPOINT ["proxy-docker-entrypoint.sh"]

# --------------------------------------------------------------------
# Compatibility stage: docservice
#
# This stage is kept for backward compatibility
#
# No additional files or configuration are added here; the image
# is identical to `docs` except for the default execution mode
# --------------------------------------------------------------------
FROM docs AS docservice
CMD ["docservice"]

# --------------------------------------------------------------------
# Compatibility stage: converter
#
# This stage is kept for backward compatibility
#
# No additional files or configuration are added here; the image
# is identical to `docs` except for the default execution mode
# --------------------------------------------------------------------
FROM docs AS converter
CMD ["converter"]

# --------------------------------------------------------------------
# Compatibility stage: adminpanel
#
# This stage is kept for backward compatibility
#
# No additional files or configuration are added here; the image
# is identical to `docs` except for the default execution mode
# --------------------------------------------------------------------
FROM docs AS adminpanel
CMD ["adminpanel"]

# --------------------------------------------------------------------
# Example: ONLYOFFICE Docs integration example (Node.js test app)
#
# Built from the same documentserver package as the other images:
# the prebuilt `example` binary and its configs are copied from
# ds-service, so the example always matches the packaged Docs version
# --------------------------------------------------------------------
FROM debian:trixie-slim AS example
LABEL maintainer Ascensio System SIA <support@onlyoffice.com>
ARG COMPANY_NAME=onlyoffice
ENV NODE_ENV=production-linux \
    NODE_CONFIG_DIR=/etc/$COMPANY_NAME/documentserver-example \
    NODE_DISABLE_COLORS=1 \
    PKG_NATIVE_CACHE_PATH=/tmp/.cache
# wget is used by the docker-compose healthcheck
RUN apt-get update && \
    apt-get install -y --no-install-recommends wget && \
    rm -rf /var/lib/apt/lists/* && \
    groupadd --system --gid 1001 ds && \
    useradd --system -g ds --no-create-home --shell /sbin/nologin --uid 1001 ds
COPY --from=ds-base /usr/local/bin/dumb-init /usr/local/bin/dumb-init
COPY --from=ds-service \
    /etc/$COMPANY_NAME/documentserver-example/default.json \
    /etc/$COMPANY_NAME/documentserver-example/production-linux.json \
    /etc/$COMPANY_NAME/documentserver-example/data.json \
    /etc/$COMPANY_NAME/documentserver-example/
COPY --chown=ds:ds --from=ds-service \
    /var/www/$COMPANY_NAME/documentserver-example/example \
    /var/www/$COMPANY_NAME/documentserver-example/example
COPY --chown=ds:ds --from=ds-service \
    /var/lib/$COMPANY_NAME/documentserver-example \
    /var/lib/$COMPANY_NAME/documentserver-example
COPY example-docker-entrypoint.sh /usr/local/bin/
WORKDIR /var/www/$COMPANY_NAME/documentserver-example
EXPOSE 3000
USER ds
ENTRYPOINT ["dumb-init", "--", "example-docker-entrypoint.sh"]
CMD ["./example"]

FROM python:3.13-bookworm AS builder
RUN pip install redis psycopg2  PyMySQL pika python-qpid-proton func_timeout requests kubernetes==37.0.3 flask

FROM python:3.13-slim-bookworm AS utils
ARG COMPANY_NAME=onlyoffice
ARG TARGETARCH
ARG DS_VERSION_HASH
ENV DS_VERSION_HASH=$DS_VERSION_HASH
COPY --from=ds-base /usr/local/bin/dumb-init /usr/local/bin/dumb-init
COPY --from=ds-base /opt/oracle/instantclient_23_7 /oracle/instantclient
COPY --from=builder /usr/local/lib/python3.13/site-packages /usr/local/lib/python3.13/site-packages
RUN apt update && \
    apt-get install -y curl wget gnupg2 lsb-release jq xxd procps libaio1 unzip && \
    echo "deb http://apt.postgresql.org/pub/repos/apt/ $(lsb_release -cs)-pgdg main" > /etc/apt/sources.list.d/pgdg.list && \
    wget --quiet -O - https://www.postgresql.org/media/keys/ACCC4CF8.asc | apt-key add - && \
    curl -sSL https://packages.microsoft.com/keys/microsoft.asc | tee /etc/apt/trusted.gpg.d/microsoft.asc && \
    echo "deb [arch=${TARGETARCH}] https://packages.microsoft.com/debian/$(lsb_release -rs)/prod $(lsb_release -cs) main" | tee /etc/apt/sources.list.d/mssql.list && \
    apt-get update && \
    ACCEPT_EULA=Y apt install -y postgresql-client-17 default-mysql-client mssql-tools18 unixodbc-dev && \
    curl -LO \
    https://dl.k8s.io/release/`curl \
      -L -s https://dl.k8s.io/release/stable.txt`/bin/linux/${TARGETARCH}/kubectl && \
    chmod +x ./kubectl && \
    mv ./kubectl /usr/local/bin/kubectl && \
    mkdir /oracle/sqlplus /dameng /scripts && \
    ORACLE_ARCH=$(uname -m | sed 's/x86_64/x64/; s/aarch64/arm64/') && \
    wget -O /oracle/sqlplus/sqlplus.zip https://download.oracle.com/otn_software/linux/instantclient/2370000/instantclient-sqlplus-linux.${ORACLE_ARCH}-23.7.0.25.01.zip && \
    unzip -o /oracle/sqlplus/sqlplus.zip -d /oracle/sqlplus && \
    mv /oracle/sqlplus/instantclient_23_7/* /oracle/instantclient/ && \
    rm -rf /oracle/sqlplus && \
    groupadd --system -g 1006 ds && \
    useradd --system -g ds -d /home/ds -s /bin/bash -u 101 ds && \
    chown -R ds:ds /scripts && \
    chmod +x /usr/local/bin/dumb-init && \
    rm -rf /var/lib/apt/lists/*
COPY --chown=ds:ds --from=ds-service \
    /var/www/$COMPANY_NAME/documentserver/server/schema \
    /scripts/schema
COPY scripts/sqlplus /usr/bin/sqlplus
COPY scripts/disql /usr/bin/disql
COPY --from=onlyoffice/damengdb:8.1.2 /opt/dmdbms/bin /dameng
USER ds

FROM statsd/statsd AS metrics
ARG COMPANY_NAME=onlyoffice
COPY --from=ds-service /var/www/$COMPANY_NAME/documentserver/server/Metrics/config/config.js /usr/src/app/config.js

FROM postgres:$POSTGRES_VERSION AS db
ARG COMPANY_NAME=onlyoffice
COPY --from=ds-service /var/www/$COMPANY_NAME/documentserver/server/schema/postgresql/createdb.sql /docker-entrypoint-initdb.d/

FROM mysql:$MYSQL_VERSION AS mysqldb
ARG COMPANY_NAME=onlyoffice
COPY --chmod=777 --from=ds-service /var/www/$COMPANY_NAME/documentserver/server/schema/mysql/createdb.sql /docker-entrypoint-initdb.d/

FROM mariadb:$MARIADB_VERSION AS db-mariadb
ARG COMPANY_NAME=onlyoffice
COPY --from=ds-service /var/www/$COMPANY_NAME/documentserver/server/schema/mysql/createdb.sql /docker-entrypoint-initdb.d/
