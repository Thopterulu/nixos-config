{ pkgs, ... }:

{
  home.packages = with pkgs; [
    helm-ls        # Helm language server
    skopeo
    yq-go
    openconnect
    oras
    copier         # project templating
    dyff           # YAML diff
    k9s              # TUI for Kubernetes cluster management
    terraform        # Infrastructure as Code provisioning
    ansible          # Configuration management and automation
    google-cloud-sdk # GCP CLI (gcloud, gsutil, bq)
    helmfile         # Declarative Helm chart deployments
    sops             # Encrypted secrets in YAML/JSON (age, GPG, KMS)
    yaml-language-server # YAML LSP (k8s/helm schemas)
    # K8S
    kubectl          # Kubernetes CLI
    kubernetes-helm  # Kubernetes package manager
    kubelogin-oidc # kubectl oidc-login plugin (int128)
    kubeswitch     # `switcher` kubeconfig/context switcher
    kubie            # Kubernetes context/namespace switcher
    k3d              # k3s clusters in Docker
    velero         # k8s backup/restore CLI
    # NETWORK
    tcpdump          # Packet capture (capture needs root: `sudo -E tcpdump`)
    termshark        # TUI for pcap analysis (wraps tshark)
    nmap             # Port/service scanner (SYN scans need root)
    lazydocker       # TUI for Docker containers and images
    trivy            # Container and filesystem security scanner
    vulnix           # CVE scanner for the Nix store (matches derivations against NVD)
  ];
}
