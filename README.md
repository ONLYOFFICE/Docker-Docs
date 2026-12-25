## Overview
[![Multi-arch build](https://github.com/ONLYOFFICE/Docker-Docs/actions/workflows/build.yaml/badge.svg)](https://github.com/ONLYOFFICE/Docker-Docs/actions/workflows/build.yaml)

ONLYOFFICE Docs is an open-source office suite that comprises all the tools you need to work with documents, spreadsheets, presentations, PDFs, and PDF forms. The suite supports office files of all popular formats (DOCX, ODT, XLSX, ODS, CSV, PPTX, ODP, etc.) and enables collaborative editing in real time.

This set of images contain the same functionality as [Document Server](https://github.com/ONLYOFFICE/DocumentServer) but internal services are decoupled into multiple containers.

This repository is intended for images used in the Document Server [Helm package for Kubernetes](https://github.com/ONLYOFFICE/Kubernetes-Docs), which allows deploying it into a cluster.

## Functionality

* ONLYOFFICE Document Editor
* ONLYOFFICE Spreadsheet Editor
* ONLYOFFICE Presentation Editor
* Collaborative editing
* Hieroglyph support
* Support for all the popular formats: DOC, DOCX, TXT, ODT, RTF, ODP, EPUB, ODS, XLS, XLSX, CSV, PPTX, HTML

By default, ONLYOFFICE Docs includes only editors without any document management system. ONLYOFFICE Docs can be used as a part of [ONLYOFFICE Workspace](#onlyoffice-workspace) or with third-party sync&share solutions (e.g. Nextcloud, ownCloud, Seafile) to enable collaborative editing within their interface. 

ONLYOFFICE Docs has three editions - [Community, Enterprise and Developer](https://github.com/ONLYOFFICE/DocumentServer?tab=readme-ov-file#onlyoffice-docs-editions). Clustering is available only for commercial builds (Enterprise and Developer Edition).

## Recommended system requirements

* **RAM**: 4 GB or more
* **CPU**: dual-core 2 GHz or higher
* **Swap**: at least 2 GB
* **HDD**: at least 2 GB of free space
* **Distribution**: 64-bit Red Hat, CentOS or other compatible distributive with kernel version 3.8 or later, 64-bit Debian, Ubuntu or other compatible distributive with kernel version 3.8 or later
* **Docker**: version 1.9.0 or later
* **Docker-compose**: version 1.28.0 or later

## Building ONLYOFFICE Docs

### Cloning this repository

To clone this repository, run the following command:

```bash
git clone https://github.com/ONLYOFFICE/Docker-Docs.git
```

Go to the Docker-Docs directory.

### Adding custom Fonts (optional)

To add your custom fonts to the images, add your custom fonts to the `fonts` directory.

### Adding Plugins (optional)

To add plugins to the images, add the folder with the plugin code to the `plugins` directory.

### Adding custom Dictionaries (optional)

To add your custom dictionaries to the images, please add your custom dictionaries into the `dictionaries` directory before the build.

### Building images

To build images, please follow these steps

#### 1. Change the variables

Change the value of the `ACCOUNT_NAME` variable in the `.env` file. It must contain the account name in Docker Hub. If necessary, change the values of the variables `PREFIX_NAME` and `DOCKER_TAG` in the `.env` file.

Also, depending on the solution type, specify the required value for the `PRODUCT_EDITION` variable in the `.env` file.

Possible values:
  - `-de`. For commercial Developer Edition, (by default)
  - `-ee`. For commercial Enterprise Edition.

If you want to use a ONLYOFFICE Docs version other than the latest one, specify the version you need in the `RELEASE_VERSION` variable. If no value is defined, the latest up-to-date version will be used.

If you are not using the script `build.sh` to build images, then change the value in the `DS_VERSION_HASH` variable at each build. This variable defines the hash that will be appended to the ONLYOFFICE Docs version in the request URLs.

If you want to build images with no plugins at all, then change the value of the `DOCKERFILE` variable to `Dockerfile.noplugins` in the `.env` file.

#### 2. Run the build

To start the build, run the following command:

```bash
./build.sh
```

#### 3. Publish the images to the image repository

Log in to the local host:

```bash
docker login
```

To publish the images, run the following command:

```bash
docker-compose -f build.yml push
```

## Running ONLYOFFICE Docs

Execute the following command:

```bash
docker-compose up -d
```

To stop ONLYOFFICE Docs, type:

```bash
docker-compose down
```

#### Services scaling

Converter and docservice can be scaled by changing the [replicas](https://github.com/ONLYOFFICE/Docker-Docs/blob/master/docker-compose.yml#L27) parameter in the compose file. 

You can also set the number of replicas manualy when you deploy services with compose, for example:

```
docker compose up -d --scale docservice=3
```

NOTE: If you wanna scale your container on runtime it is necessary to deploy services through docker swarm. After that you can scale in runtime, for example:

```
docker service scale <deploy_name>_docservice=2
```

#### Available configuration parameters

ONLYOFFICE Docs consists of set of images:

- onlyoffice/docs-proxy
- onlyoffice/docs-docservice
- onlyoffice/docs-converter
- onlyoffice/docs-example

Each of them can be configured by environment variables. Please refer to your docker orchestrating system for details.

Below is the complete list of parameters for `onlyoffice/docs-proxy`.
- **DOCSERVICE_HOST_PORT**: Defaults to `localhost:8000`.
- **EXAMPLE_HOST_PORT**: Defaults to `localhost:3000`.
- **NGINX_ACCESS_LOG**: Defines the nginx config [access_log](https://nginx.org/en/docs/http/ngx_http_log_module.html#access_log) directive. Defaults to `off`.
- **NGINX_GZIP_PROXIED**: Defines the nginx config [gzip_proxied](https://nginx.org/en/docs/http/ngx_http_gzip_module.html#gzip_proxied) directive. Defaults to `any`.
- **NGINX_CLIENT_MAX_BODY_SIZE**: Defines the nginx config [client_max_body_size](https://nginx.org/en/docs/http/ngx_http_core_module.html#client_max_body_size) directive. Defaults to `100m`.
- **NGINX_WORKER_CONNECTIONS**: Defines the nginx config [worker_connections](https://nginx.org/en/docs/ngx_core_module.html#worker_connections) directive. Defaults to `4096`.
- **NGINX_WORKER_PROCESSES**: Defines the nginx config [worker_processes](https://nginx.org/en/docs/ngx_core_module.html#worker_processes) directive.
- **SECURE_LINK_SECRET**: Defines secret for the nginx config directive [secure_link_md5](http://nginx.org/en/docs/http/ngx_http_secure_link_module.html#secure_link_md5). Defaults to `verysecretstring`.
- **INFO_ALLOWED_IP**: Defines ip addresses for accessing the info page. You can specify multiple values separated by a space.
- **INFO_ALLOWED_USER**: Defines user name for accessing the info page. If not set to, [Nginx Basic Authentication](https://nginx.org/en/docs/http/ngx_http_auth_basic_module.html) will not be applied to access the info page.
- **INFO_ALLOWED_PASSWORD**: Defines user password for accessing the info page. Used if `INFO_ALLOWED_USER` is set.
- **NGINX_TRUSTED_PROXIES**: Defines additional rules for the peers whose `X-Forwarded-*` headers are trusted (see [Trusted proxies](#trusted-proxies)). Rules are separated by `;`, each rule has the format `<address> [1|0]`, where `<address>` is an exact IP address or a regular expression starting with `~`, `1` trusts the peer (default) and `0` distrusts it. Example: `~^203\.0\.113\. 1; ~^10\.0\. 0`. Also supported by the `onlyoffice/docs-balancer` image.

#### Trusted proxies

The proxy (`onlyoffice/docs-proxy`) accepts the `X-Forwarded-Proto`, `X-Forwarded-Host`, `X-Forwarded-Prefix`, `X-Forwarded-For` and `Cloudfront-Forwarded-Proto` headers only from trusted peers. The balancer (`onlyoffice/docs-balancer`) accepts the `X-Forwarded-Proto`, `X-Forwarded-Prefix`, `X-Forwarded-For` (passed as `X-Original-Forwarded-For`) and `Cloudfront-Forwarded-Proto` headers only from trusted peers, and always sets `X-Forwarded-Host` to `Host` and `X-Forwarded-For` to the peer address. The peer is the address of the direct TCP connection, not a header value. By default, loopback, private (`10.0.0.0/8`, `172.16.0.0/12`, `192.168.0.0/16`), CGNAT (`100.64.0.0/10`) and IPv6 unique local (`fc00::/7`) addresses are trusted. For other peers, these headers are ignored: the request scheme and `Host` are used, `X-Forwarded-Prefix`, `Cloudfront-Forwarded-Proto` and `X-Original-Forwarded-For` are not passed, and `X-Forwarded-For` is set to the peer address.

If a reverse proxy or a load balancer that terminates client connections reaches the containers from a public address, add it with `NGINX_TRUSTED_PROXIES`. If the containers are reachable from untrusted hosts in a private network (for example, Kubernetes nodes when a `LoadBalancer` service uses `externalTrafficPolicy: Cluster`), distrust these ranges with `0` rules.

Instead of the variable, the rules can be mounted as a file to `/etc/nginx/includes/http-trusted-proxies.conf`. Each line has the format `"<address>" 1;` or `"<address>" 0;`. Rules from the variable and from the file take precedence over the default ranges. If the same address matches rules from both sources, the rule from `NGINX_TRUSTED_PROXIES` wins.

Below is the complete list of parameters for `onlyoffice/docs-docservice`, `onlyoffice/docs-converter`.
- **DB_TYPE**: The database type. Supported values are `postgres`, `mariadb` or `mysql`. Defaults to `postgres`.
- **DB_HOST**: The IP address or the name of the host where the database server is running.
- **DB_PORT**: The database server port number. Default to `5432`.
- **DB_NAME**: The name of a database to use. Should be existing on startup.
- **DB_USER**: The new user name with superuser permissions for the database account.
- **DB_PWD**: The password set for the database account.
- **DB_SCHEMA**: Database schema name. The name must be in lowercase. Should be existing on startup.
- **AMQP_TYPE**: Defines the message broker type. Defaults to `rabbitmq`. Possible values are `rabbitmq` or `activemq`.
- **AMQP_PROTO**: The protocol for the connection to AMQP server. Default to `amqp`. Possible values are `amqp`, `amqps`.
- **AMQP_USER**: The username for the AMQP server account.
- **AMQP_PWD**: The password set for the AMQP server account.
- **AMQP_HOST**: The IP address or the name of the host where the AMQP server is running.
- **AMQP_PORT**: The port for the connection to AMQP server. Default to `5672`.
- **AMQP_VHOST**: The virtual host for the connection to AMQP server. Default to `/`.
- **AMQP_QUEUE_TYPE**: Defines the type of RabbitMQ queues used by Docs. Default to `classic`. Possible values are `classic` or `quorum`. `quorum` requires a RabbitMQ cluster and replicates queues across its nodes. Not used if `AMQP_TYPE` is set to `activemq`.
- **REDIS_CONNECTOR_NAME**: Defines which connector to use to connect to Redis. Default to `redis`. If you need to connect to Redis Sentinel, set the value `ioredis`.
- **REDIS_SERVER_HOST**: The IP address or the name of the host where the Redis server is running.
- **REDIS_SERVER_PORT**:  The Redis server port number. Default to `6379`.
- **REDIS_SERVER_USER**: The Redis user name.
- **REDIS_SERVER_PWD**: The password set for the Redis account.
- **REDIS_SERVER_DB_NUM**: Number of the redis logical database to be [selected](https://redis.io/commands/select/). Default to `0`.
- **REDIS_SERVER_TLS_ENABLED**: Enables TLS for the connection to Redis Standalone (`socket.tls`). Not used if `REDIS_CLUSTER_NODES` is set or `REDIS_CONNECTOR_NAME` is set to `ioredis`. Defaults to `false`.
- **REDIS_SENTINEL_NODES**: List of Redis Sentinel Nodes. There is no need to specify every node, 3 should be enough. You can specify multiple values separated by a space. It must be specified in the `host:port` format.
- **REDIS_SENTINEL_GROUP_NAME**: Name of a group of Redis instances composed of a master and one or more slaves. Default to `mymaster`.
- **REDIS_SENTINEL_USERNAME**: The user name for the Redis Sentinel nodes ([ACL](https://redis.io/docs/management/security/acl/), Redis 6.2+). Used if `REDIS_CONNECTOR_NAME` is set to `ioredis`. Default to empty.
- **REDIS_SENTINEL_PWD**: The password set for the Redis Sentinel nodes. Default to empty.
- **REDIS_SENTINEL_TLS_ENABLED**: Enables TLS for the connection to Redis Sentinel nodes and to the master/replicas discovered via Sentinel. Used if `REDIS_CONNECTOR_NAME` is set to `ioredis`. Defaults to `false`.
- **REDIS_CLUSTER_NODES**: List of nodes in the Redis cluster. There is no need to specify every node in the cluster, 3 should be enough. You can specify multiple values separated by a space. It must be specified in the `host:port` format.
- **REDIS_CLUSTER_TLS_ENABLED**: Enables TLS for the connection to the Redis cluster (`rediss://` scheme for root nodes and `socket.tls` for all cluster nodes). Used if `REDIS_CLUSTER_NODES` is set. Defaults to `false`.
- **REDIS_TLS_VERIFY**: Defines whether the Redis server TLS certificate is verified. Applies to Redis Standalone, Redis Cluster and Redis Sentinel if TLS is enabled. Defaults to `true`.
- **JWT_ENABLED**: Specifies the enabling the JSON Web Token validation by the ONLYOFFICE Docs. Common for inbox and outbox requests. Defaults to `true`.
- **JWT_ENABLED_INBOX**: Specifies the enabling the JSON Web Token validation by the ONLYOFFICE Docs only for inbox requests. Default, the value of the variable `JWT_ENABLED` is used.
- **JWT_ENABLED_OUTBOX**: Specifies the enabling the JSON Web Token validation by the ONLYOFFICE Docs only for outbox requests. Default, the value of the variable `JWT_ENABLED` is used.
- **JWT_SECRET**: Defines the secret key to validate the JSON Web Token in the request to the ONLYOFFICE Docs. Common for inbox and outbox requests. Defaults to `developer-only-not-a-real-secret`.
- **JWT_SECRET_INBOX**: Defines the secret key to validate the JSON Web Token in the request to the ONLYOFFICE Docs only for inbox requests. Default, the value of the variable `JWT_SECRET` is used.
- **JWT_SECRET_OUTBOX**: Defines the secret key to validate the JSON Web Token in the request to the ONLYOFFICE Docs only for outbox requests. Default, the value of the variable `JWT_SECRET` is used.
- **JWT_HEADER**: Defines the http header that will be used to send the JSON Web Token. Common for inbox and outbox requests. Defaults to `Authorization`.
- **JWT_HEADER_INBOX**: Defines the http header that will be used to send the JSON Web Token only for inbox requests. Default, the value of the variable `JWT_HEADER` is used.
- **JWT_HEADER_OUTBOX**: Defines the http header that will be used to send the JSON Web Token only for outbox requests. Default, the value of the variable `JWT_HEADER` is used.
- **JWT_IN_BODY**: Specifies the enabling the token validation in the request body to the ONLYOFFICE Docs. Defaults to `false`.
- **LOG_LEVEL**: Defines the type and severity of a logged event. Default to `WARN`. Possible values are `ALL`, `TRACE`, `DEBUG`, `INFO`, `WARN`, `ERROR`, `FATAL`, `MARK`, `OFF`.
- **LOG_TYPE**: Defines the format of a logged event. Default to `pattern`. Possible values are `pattern`, `json`, `basic`, `coloured`, `messagePassThrough`, `dummy`.
- **LOG_PATTERN**: Defines the log [pattern](https://github.com/log4js-node/log4js-node/blob/master/docs/layouts.md#pattern-format) if `LOG_TYPE=pattern`. Default to `[%d] [%p] [%X{TENANT}] [%X{DOCID}] [%X{USERID}]%x{usid} %c - %.10000m`.
- **METRICS_ENABLED**: Specifies the enabling StatsD for ONLYOFFICE Docs. Defaults to `false`.
- **METRICS_HOST**: Defines StatsD listening host. Defaults to `localhost`.
- **METRICS_PORT**: Defines StatsD listening port. Defaults to `8125`.
- **METRICS_PREFIX**: Defines StatsD metrics prefix for backend services. Defaults to `ds.`.
- **ALLOW_PRIVATE_IP_ADDRESS**: Defines if it is allowed to connect private IP address or not. Defaults to `false`.
- **ALLOW_META_IP_ADDRESS**: Defines if it is allowed to connect meta address or not. Defaults to `false`.
- **ALLOW_IP_ADDRESS_LIST**: Defines the list of IP addresses allowed to connect. This values are preferred than denyAddressList. Defaults to `[]`.
- **DENY_IP_ADDRESS_LIST**: Defines the list of IP addresses deny to connect. Defaults to `[]`.
- **IP_FILTER_RULES**: Defines the IP filter rules (`services.CoAuthoring.ipfilter.rules`). Rules are separated by `;`, each rule has the format `allowed <address>` or `deny <address>`, where `<address>` is an IP address, a domain name or `*`. Rules are applied in the specified order. Example: `allowed my.example.com; allowed 192.168.1.1; deny *`. If not set, the default rule `allowed *` is used.

Below is the complete list of parameters for `onlyoffice/docs-example`.
- **DS_URL**: Specifies ONLYOFFICE Docs server address. Defaults to `/`. You have specyfing this field to correct work ONLYOFFICE Docs Example. Example `http://onlyoffice-docs-address/`.
- **JWT_ENABLED**: Specifies the enabling the JSON Web Token validation by the ONLYOFFICE Docs. Defaults to `false`.
- **JWT_SECRET**: Defines the secret key to validate the JSON Web Token in the request to the ONLYOFFICE Docs. Defaults to `developer-only-not-a-real-secret`.
- **JWT_HEADER**: Defines the http header that will be used to send the JSON Web Token. Defaults to `Authorization`.
- **WOPI_ENABLED**: Specifies the enabling the wopi handlers. Defaults to `false`.
- **WOPI_PRIVATE_KEY**: Defines the private key that signs the ONLYOFFICE Docs request
- **WOPI_PRIVATE_KEY_OLD**: Defines the old private key that signs the ONLYOFFICE Docs request
- **WOPI_PUBLIC_KEY**: Defines the public key that the integrator uses to check the private key
- **WOPI_PUBLIC_KEY_OLD**: Defines the old public key that the integrator uses to check the old private key
- **WOPI_MODULUS_KEY**: Defines the RSA modulus in the Base64-encoded format that is used to retrieve the public key
- **WOPI_MODULUS_KEY_OLD**: Defines the old RSA modulus in the Base64-encoded format that is used to retrieve the old public key
- **WOPI_EXPONENT_KEY**: Defines the RSA exponent in the Base64-encoded format that is used to retrieve the public key
- **WOPI_EXPONENT_KEY_OLD**: Defines the old RSA exponent in the Base64-encoded format that is used to retrieve the old public key

## Project Information

Official website: [https://www.onlyoffice.com/](https://www.onlyoffice.com/ "https://www.onlyoffice.com/")

Code repository: [https://github.com/ONLYOFFICE/DocumentServer](https://github.com/ONLYOFFICE/DocumentServer "https://github.com/ONLYOFFICE/DocumentServer")

License: [GNU AGPL v3.0](https://help.onlyoffice.com/products/files/doceditor.aspx?fileid=4358397&doc=K0ZUdlVuQzQ0RFhhMzhZRVN4ZFIvaHlhUjN2eS9XMXpKR1M5WEppUk1Gcz0_IjQzNTgzOTci0 "GNU AGPL v3.0")

ONLYOFFICE Docs on official website: [http://www.onlyoffice.com/office-suite.aspx](http://www.onlyoffice.com/office-suite.aspx "http://www.onlyoffice.com/office-suite.aspx")

List of available integrations: [http://www.onlyoffice.com/all-connectors.aspx](http://www.onlyoffice.com/all-connectors.aspx "http://www.onlyoffice.com/all-connectors.aspx")

## ONLYOFFICE Workspace

ONLYOFFICE Docs packaged as Document Server is a part of **ONLYOFFICE Workspace** that also includes ONLYOFFICE Groups (packaged as [Community Server](https://github.com/ONLYOFFICE/CommunityServer "Community Server")), [Mail Server](https://github.com/ONLYOFFICE/Docker-MailServer "Mail Server"), Control Panel and Talk (instant messaging app). 

## User feedback and support

If you have any problems with or questions about this image, please visit our official forum to find answers to your questions: [forum.onlyoffice.com][1] or you can ask and answer ONLYOFFICE development questions on [Stack Overflow][2].

  [1]: https://forum.onlyoffice.com
  [2]: http://stackoverflow.com/questions/tagged/onlyoffice
