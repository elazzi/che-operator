<!-- SPDX-License-Identifier: EPL-2.0 -->

# Eclipse Che Enterprise Profile for Ubuntu MicroK8s

This sample provides a production-hardened `org.eclipse.che/v2` `CheCluster` configuration tailored for **on-premises Ubuntu MicroK8s** clusters with:

- **Direct Routable IPv4 Pods:** Calico BGP non-NAT IP pool (`cni.projectcalico.org/ipv4pools: '["che-workspaces-routable"]'`) so Native Windows VS Code Remote-SSH connects directly to workspace pods over TCP `2222` without port-forwarding or `kubeconfig`.
- **Storage Profile Option A — Dell PowerStore CSI (`powerstore_entra`):** `per-workspace` `ReadWriteOnce` block storage (`storageClass: powerstore-ext4`, `30Gi`, `VolumeSnapshot` thin-clones) with `persistUserHome.enabled: true` and `fsGroupChangePolicy: OnRootMismatch`.
- **Storage Profile Option B — Shared NFSv4 Sparse `ext4` CSI (`nfs_ext4_entra`):** `per-workspace` `ReadWriteOnce` storage backed by `storageClass: che-nfs-ext4` (`che-nfs-ext4-csi`), mapping each workspace PVC to a loop-mounted sparse `ext4` disk image with split-brain lock + heartbeat, `e2fsck -p`, online `ControllerExpandVolume`/`NodeExpandVolume`, and `VolumeContentSource` cloning. Sets `persistUserHome.enabled: false` to avoid multi-`subPath` `CreateContainerConfigError` on NFS-backed mounts while keeping persistent state under `/projects`.
- **Minimum Workspace Memory Floor (`2Gi`):** Sets `defaultContainerResources.limits.memory: 2Gi` (`256Mi` request) so VS Code Server, IntelliJ backends, and trust dialogs remain responsive without cgroup OOM-thrashing.
- **Azure Entra ID OIDC + Redis Session Store:** Uses `identityToken: id_token` for MicroK8s `kube-apiserver` validation and offloads `oauth2-proxy` session state to in-cluster Redis (`che-redis`) to prevent 4 KB browser cookie overflow.
- **Multi-Window VS Code, JetBrains Gateway & Self-Service SSH CLI:** Injects `che-agent` (`v2.0.2`) globally via `spec.devEnvironments.initContainers` (zero `devworkspace-operator` fork required), supports multi-window Native VS Code (`?windowId=_blank`) and IntelliJ IDEA (`jetbrains-gateway://`), pairs with `curl -fsSL <console>/cli/install.sh | sh` + `che-ssh-auth doctor`, and configures `elazzi/che-dashboard` with `CHE_AI_COPILOT_ENTERPRISE_ONLY=true` and Entra ID group-scoped template filtering.

## Companion Extensions Repository

All companion MicroK8s manifests, admission webhooks, `che-nfs-ext4-csi`, SSH CA, Copilot Enterprise egress proxy, lifecycle controller, and Windows onboarding scripts live in:

- **[elazzi/che-microk8s-extensions](https://github.com/elazzi/che-microk8s-extensions)**

## Quick Apply

1. Configure MicroK8s `kube-apiserver` OIDC flags, Calico BGP pool, storage (`powerstore-ext4` or `che-nfs-ext4`), Redis session store, and the `che-extensions` suite from [`elazzi/che-microk8s-extensions`](https://github.com/elazzi/che-microk8s-extensions).
2. Create the Entra ID OIDC client secret in `eclipse-che`:

   ```bash
   kubectl create secret generic che-entra-oidc-secret -n eclipse-che \
     --from-literal=oAuthSecret='<AZURE_ENTRA_CLIENT_SECRET>'
   kubectl label secret che-entra-oidc-secret -n eclipse-che \
     app.kubernetes.io/part-of=che.eclipse.org
   ```

3. Choose either [org.eclipse.che_v2_checluster_microk8s_powerstore_entra.yaml](./org.eclipse.che_v2_checluster_microk8s_powerstore_entra.yaml) (SAN) or [org.eclipse.che_v2_checluster_microk8s_nfs_ext4_entra.yaml](./org.eclipse.che_v2_checluster_microk8s_nfs_ext4_entra.yaml) (shared NFSv4 sparse `ext4`), replace placeholders (`<CHE_DOMAIN>`, `<AZURE_ENTRA_TENANT_ID>`, `<CHE_APP_CLIENT_ID>`, `<OID-COPILOT-ENTERPRISE>`), and apply:

   ```bash
   kubectl apply -f config/samples/microk8s-enterprise/org.eclipse.che_v2_checluster_microk8s_powerstore_entra.yaml
   ```
