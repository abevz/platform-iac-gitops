#!/bin/sh
set -eu

cd "$(dirname "$0")/.."
kubeconform=${KUBECONFORM:-kubeconform}
version=$("$kubeconform" -v)
if [ "$version" != v0.8.0 ]; then
    printf 'Expected kubeconform v0.8.0, got %s\n' "$version" >&2
    exit 1
fi

# KindSuffix shortens dotted groups. Only query the Kubernetes catalog for
# built-in API groups from the v1.37.2 OpenAPI index, so a custom group such
# as networking.example.org cannot use the networking.k8s.io schema.
kubernetes_groups='"v1" "admissionregistration.k8s.io" "apiextensions.k8s.io"
    "apiregistration.k8s.io" "apps" "authentication.k8s.io" "authorization.k8s.io"
    "autoscaling" "batch" "certificates.k8s.io" "coordination.k8s.io"
    "discovery.k8s.io" "events.k8s.io" "flowcontrol.apiserver.k8s.io"
    "internal.apiserver.k8s.io" "lifecycle.k8s.io" "networking.k8s.io"
    "node.k8s.io" "policy" "rbac.authorization.k8s.io" "resource.k8s.io"
    "scheduling.k8s.io" "storage.k8s.io" "storagemigration.k8s.io"'
kubernetes_schemas="https://raw.githubusercontent.com/yannh/kubernetes-json-schema/e62c03bd5a52fd34ff6ac28d083e2a300e0ae7c1/{{.NormalizedKubernetesVersion}}-standalone{{.StrictSuffix}}/{{if eq .Group $kubernetes_groups}}{{.ResourceKind}}{{.KindSuffix}}{{else}}non-kubernetes-group{{end}}.json"
custom_schemas='https://raw.githubusercontent.com/datreeio/CRDs-catalog/b50f3fbc45169a14b6d2d3f767b32fd96ef4a3fa/{{.Group}}/{{.ResourceKind}}_{{.ResourceAPIVersion}}.json'
# The v1.37.2 catalog omits CustomResourceDefinition. Use a local schema
# derived from the official v1.37.2 apiextensions OpenAPI document.
local_schemas='./tools/kubeconform-schemas/{{.Group}}/{{.ResourceKind}}_{{.ResourceAPIVersion}}.json'

# Scan the whole checkout, excluding Git internals and known non-manifest inputs.
find . -path './.git' -prune -o \
    -type f \( -name '*.yaml' -o -name '*.yml' -o -name '*.json' \) \
    ! -path './.github/*' \
    ! -path './tools/kubeconform-schemas/apiextensions.k8s.io/customresourcedefinition_v1.json' \
    -exec "$kubeconform" -strict -summary -kubernetes-version 1.37.2 \
        -schema-location "$local_schemas" \
        -schema-location "$kubernetes_schemas" \
        -schema-location "$custom_schemas" {} +
