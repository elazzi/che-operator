<!-- SPDX-License-Identifier: EPL-2.0 -->

# Eclipse Che Enterprise Profile for Ubuntu MicroK8s

This sample provides a production-hardened `org.eclipse.che/v2` `CheCluster` configuration tailored for **on-premises Ubuntu MicroK8s** clusters with:

- **Direct Routable IPv4 Pods:** Calico BGP non-NAT IP pool (`cni.projectcalico.org/ipv4pools: '["che-workspaces-routable"]'`) so Native Windows VS Code Remote-SSH connects directly to workspace pods over TCP `2222` without port-forwarding or `kubeconfig`.
- **Dell PowerStore CSI Storage:** `per-workspace` `ReadWriteOnce` block storage (`storageClass: powerstore-ext4`, `30Gi`) with `persistUserHome.enabled: true` and `fsGroupChangePolicy: OnRootMismatch` so `/projects` and `/home/user/.vscode-server` persist cleanly across restarts.
- **Azure Entra ID OIDC + Redis Session Store:** Uses `identityToken: id_token` for MicroK8s `kube-apiserver` validation and offloads `oauth2-proxy` session state to in-cluster Redis (`che-redis`) to prevent 4 KB browser cookie overflow.
- **Dual VS Code & Copilot Enterprise RBAC:** Injects `che-agent` globally via `spec.devEnvironments.initContainers` (zero `devworkspace-operator` fork required) and configures the forked `elazzi/che-dashboard` with `CHE_AI_COPILOT_ENTERPRISE_ONLY=true` and Entra ID group-scoped template filtering.

## Companion Extensions Repository

All companion MicroK8s manifests, admission webhooks, SSH CA, Copilot Enterprise egress proxy, lifecycle controller, and Windows onboarding scripts live in:

- **[elazzi/che-microk8s-extensions](https://github.com/elazzi/che-microk8s-extensions)**

## Quick Apply

1. Configure MicroK8s `kube-apiserver` OIDC flags, Calico BGP pool, Dell PowerStore CSI (`kubeletConfigDir: /var/snap/microk8s/common/var/lib/kubelet`), Redis session store, and the `che-extensions` suite from [`elazzi/che-microk8s-extensions`](https://github.com/elazzi/che-microk8s-extensions).
2. Create the Entra ID OIDC client secret in `eclipse-che`:

   ```bash
   kubectl create secret generic che-entra-oidc-secret -n eclipse-che \
     --from-literal=oAuthSecret='<AZURE_ENTRA_CLIENT_SECRET>'
   kubectl label secret che-entra-oidc-secret -n eclipse-che \
     app.kubernetes.io/part-of=che.eclipse.org
   ```

3. Replace placeholders (`<CHE_DOMAIN>`, `<AZURE_ENTRA_TENANT_ID>`, `<CHE_APP_CLIENT_ID>`, `<OID-COPILOT-ENTERPRISE>`) in [org.eclipse.che_v2_checluster_microk8s_powerstore_entra.yaml](./org.eclipse.che_v2_checluster_microk8s_powerstore_entra.yaml) and apply:

   ```bash
   kubectl apply -f config/samples/microk8s-enterprise/org.eclipse.che_v2_checluster_microk8s_powerstore_entra.yaml
   ```
