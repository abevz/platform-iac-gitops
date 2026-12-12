# platform-iac-gitops

Argo CD Application and Kubernetes manifest examples for a lab platform.

## Public example scope

This repository is an allowlisted public snapshot. `PUBLIC-ALLOWLIST.txt` enumerates every published path. Runtime inventories, encrypted secrets, credentials, private keys, certificates, state, saved plans, internal operations reports and personal contact data are excluded.

Domains under example.com/example.internal and addresses in 192.0.2.0/24 and 198.51.100.0/24 are documentation values. Host and cluster names are generic. The [Trivy scan policy](lab-cluster/network-policies/trivy-system/trivy-scan-jobs.yaml) retains the standard private and link-local CIDR exclusions for outbound HTTPS. Supply your own reviewed inventory, credentials, keys, backend and networking before deployment. Secret references name required runtime inputs.

Dependency versions retain the reviewed source baseline and selected patch/minor updates. Major migrations are excluded. No deployment or cloud mutation was performed when validating this snapshot.

## Example inputs

### democicd and GitLab Runner

The [democicd pipeline](https://github.com/abevz/democicd/blob/main/.gitlab-ci.yml) shows how to update [deployment.yaml](lab-cluster/democicd/deployment.yaml). **The shared [runner job policy](lab-cluster/network-policies/gitlab-runner/gitlab-runner-jobs.yaml) does not grant all the access this pipeline needs.** It selects pods in `gitlab-runner` that use the `default` service account and carry the `job.runner.gitlab.com/pod` label. Adding destinations here would grant access to unrelated jobs too.

Before running CI, pin every job image, including Trivy, to a reviewed version or digest. The [Kyverno policy](lab-cluster/kyverno-policies/disallow-latest-tag.yaml) enforces the ban on `:latest` for job pods.

Route the jobs to a project-only runner with the required tools, mirrors and network access. The shared `kubernetes` tag alone cannot isolate this project. For a Kubernetes runner, assign the job pods a dedicated service account that other projects cannot select. This puts them outside the shared selector. Give those pods their own policy for DNS and the required destinations below.

- Allow GitLab for checkout, artifacts and the GitOps API, and Harbor for Kaniko's base-image mirror, pushes, scans and signatures. Nodes pull the job images separately.
- Allow the Vault API (`vault.example.com`) for scan and sign, and for deploy when it reads the GitOps token from Vault. The shared HTTPS list omits Vault and `releases.hashicorp.com`.
- Check Alpine package repositories, Trivy database updates, the Vault CLI from HashiCorp Releases and Cosign from GitHub Releases. Verify redirect hosts and any signing service endpoints in use. Limit HTTPS access to observed, reviewed destinations or use approved mirrors and prebuilt job images.

Replace the all-zero digest with a signed image digest and configure your verification key in the [signature policy](lab-cluster/kyverno-policies/require-signed-images.yaml). The [Argo CD Application](lab-cluster/apps/democicd.yaml) targets `demo-app`. Its [Service](lab-cluster/democicd/service.yaml) maps port 80 to port 8080. The [network policy](lab-cluster/network-policies/demo-app/democicd.yaml) denies incoming connections by default.

### Prometheus agent

The [Prometheus agent](lab-cluster/prometheus-agent/deployment.yaml) expects a `prometheus-receiver-server-ca` ConfigMap in `monitoring` with the receiver's CA in `ca.crt`. Supply it separately and configure the [Vault issuer](lab-cluster/prometheus-agent/vault-issuer.yaml) for your PKI before enabling remote write.

## Local validation

Run `KUBECONFORM=/path/to/kubeconform sh tools/validate-manifests.sh` with kubeconform v0.8.0 to use the same strict schema checks as CI. Render chart versions from Application declarations with their inline values using `helm lint` and `helm template`. Do not synchronize this example directly to a live cluster.
