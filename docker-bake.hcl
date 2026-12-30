## buildx bake configurations ###
variable "TAG" {
    default = "" 
}

variable "COMPANY_NAME" { 
    default = "onlyoffice" 
}

variable "PREFIX_NAME" { 
    default = ""
} 

variable "PRODUCT_EDITION" {
    default = ""
}

variable "UTILS_EDITION" {
    default = "-de"
}

variable "DOCKERFILE" {
    default = "Dockerfile"
}

variable "DS_VERSION_HASH" {
    default = ""
}

variable "REGISTRY" {
    default = "docker.io"
}

variable "RELEASE_VERSION" {
    default = ""
}

variable "PLATFORM" {
    default = ""
}

# The package base URL is a secret read from the PRODUCT_BASEURL environment variable,
# so it is not recorded in the provenance. The public URL is used when it is empty.
# A secret is not a part of the cache key: build with --no-cache after changing only the URL.
variable "PACKAGE_SECRET" {
    default = ["id=product_baseurl,env=PRODUCT_BASEURL"]
}

group "apps" {
    targets = ["proxy", "converter", "docservice", "example"]
}

target "example" {
    target = "example"
    dockerfile = "${DOCKERFILE}"
    tags = equal("docker.io",REGISTRY) ? ["${REGISTRY}/${COMPANY_NAME}/${PREFIX_NAME}docs-example:${TAG}"] : [
                                          "${REGISTRY}/docs-example:${TAG}" ]
    platforms = ["${PLATFORM}"]
    secret = PACKAGE_SECRET
    args = {
        "PRODUCT_EDITION": "${PRODUCT_EDITION}"
        "DS_VERSION_HASH": "${DS_VERSION_HASH}"
        "RELEASE_VERSION": "${RELEASE_VERSION}"
    }
}

target "docs" {
    target = "docs"
    dockerfile = "${DOCKERFILE}"
    tags = equal("docker.io",REGISTRY) ? ["${REGISTRY}/${COMPANY_NAME}/${PREFIX_NAME}docs-cluster${PRODUCT_EDITION}:${TAG}"] : [
                                          "${REGISTRY}/docs-cluster${PRODUCT_EDITION}:${TAG}" ]
    platforms = ["${PLATFORM}"]
    secret = PACKAGE_SECRET
    args = {
        "PRODUCT_EDITION": "${PRODUCT_EDITION}"
        "DS_VERSION_HASH": "${DS_VERSION_HASH}"
        "RELEASE_VERSION": "${RELEASE_VERSION}"
    }
}

target "adminpanel" {
    target = "adminpanel"
    dockerfile = "${DOCKERFILE}"
    tags = equal("docker.io",REGISTRY) ? ["${REGISTRY}/${COMPANY_NAME}/${PREFIX_NAME}docs-adminpanel${PRODUCT_EDITION}:${TAG}"] : [
                                          "${REGISTRY}/docs-adminpanel${PRODUCT_EDITION}:${TAG}" ]
    platforms = ["${PLATFORM}"]
    secret = PACKAGE_SECRET
    args = {
        "PRODUCT_EDITION": "${PRODUCT_EDITION}"
        "RELEASE_VERSION": "${RELEASE_VERSION}"
        "DS_VERSION_HASH": "${DS_VERSION_HASH}"
    }
}

target "proxy" {
    target = "proxy"
    dockerfile = "${DOCKERFILE}"
    tags = equal("docker.io",REGISTRY) ? ["${REGISTRY}/${COMPANY_NAME}/${PREFIX_NAME}docs-proxy${PRODUCT_EDITION}:${TAG}"] : [
                                          "${REGISTRY}/docs-proxy${PRODUCT_EDITION}:${TAG}" ]
    platforms = ["${PLATFORM}"]
    secret = PACKAGE_SECRET
    args = {
        "PRODUCT_EDITION": "${PRODUCT_EDITION}"
        "DS_VERSION_HASH": "${DS_VERSION_HASH}"
        "RELEASE_VERSION": "${RELEASE_VERSION}"
    }
}

target "converter" {
    target = "converter"
    dockerfile = "${DOCKERFILE}"
    tags = equal("docker.io",REGISTRY) ? ["${REGISTRY}/${COMPANY_NAME}/${PREFIX_NAME}docs-converter${PRODUCT_EDITION}:${TAG}"] : [
                                          "${REGISTRY}/docs-converter${PRODUCT_EDITION}:${TAG}" ]
    platforms = ["${PLATFORM}"]
    secret = PACKAGE_SECRET
    args = {
        "PRODUCT_EDITION": "${PRODUCT_EDITION}"
        "DS_VERSION_HASH": "${DS_VERSION_HASH}"
        "RELEASE_VERSION": "${RELEASE_VERSION}"
    }
}

target "docservice" {
    target = "docservice"
    dockerfile = "${DOCKERFILE}"
    tags = equal("docker.io",REGISTRY) ? ["${REGISTRY}/${COMPANY_NAME}/${PREFIX_NAME}docs-docservice${PRODUCT_EDITION}:${TAG}"] : [
                                          "${REGISTRY}/docs-docservice${PRODUCT_EDITION}:${TAG}" ]
    platforms = ["${PLATFORM}"]
    secret = PACKAGE_SECRET
    args = {
        "PRODUCT_EDITION": "${PRODUCT_EDITION}"
        "DS_VERSION_HASH": "${DS_VERSION_HASH}"
        "RELEASE_VERSION": "${RELEASE_VERSION}"
    }
}

target "utils" {
    target = "utils"
    dockerfile = "${DOCKERFILE}"
    tags = equal("docker.io",REGISTRY) ? ["${REGISTRY}/${COMPANY_NAME}/${PREFIX_NAME}docs-utils:${TAG}"] : [
                                          "${REGISTRY}/docs-utils:${TAG}" ]
    platforms = ["${PLATFORM}"]
    secret = PACKAGE_SECRET
    args = {
        "PRODUCT_EDITION": "${UTILS_EDITION}"
        "DS_VERSION_HASH": "${DS_VERSION_HASH}"
        "RELEASE_VERSION": "${RELEASE_VERSION}"
    }
}

target "balancer" {
    target = "balancer"
    dockerfile = "Dockerfile.balancer"
    tags = equal("docker.io",REGISTRY) ? ["${REGISTRY}/${COMPANY_NAME}/${PREFIX_NAME}docs-balancer:${TAG}"] : [
                                          "${REGISTRY}/docs-balancer:${TAG}" ]
    platforms = ["${PLATFORM}"]
}


