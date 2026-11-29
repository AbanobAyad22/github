
#!/bin/bash

set -e

echo "===================================="
echo " Installing K3s and kubectl"
echo "===================================="

# 1. Install dependencies
if command -v dnf >/dev/null 2>&1; then
    sudo dnf install -y ca-certificates

    # Amazon Linux 2023 already provides curl-minimal
    if ! command -v curl >/dev/null 2>&1; then
        echo "ERROR: curl is missing"
        exit 1
    fi

elif command -v apt-get >/dev/null 2>&1; then
    sudo apt-get update -y
    sudo apt-get install -y curl ca-certificates

elif command -v yum >/dev/null 2>&1; then
    sudo yum install -y ca-certificates
fi

# 2. Install K3s
echo "Installing K3s..."

curl -sfL https://get.k3s.io | sudo sh -

# 3. Install standalone kubectl
echo "Installing kubectl..."

ARCH=$(uname -m)

case "$ARCH" in
    x86_64) ARCH="amd64" ;;
    aarch64|arm64) ARCH="arm64" ;;
    *)
        echo "Unsupported architecture: $ARCH"
        exit 1
        ;;
esac

KUBECTL_VERSION=$(curl -fsSL https://dl.k8s.io/release/stable.txt)

curl -fsSLO "https://dl.k8s.io/release/${KUBECTL_VERSION}/bin/linux/${ARCH}/kubectl"

sudo install -o root -g root -m 0755 kubectl /usr/local/bin/kubectl

rm -f kubectl

# 4. Configure kubectl
echo "Configuring kubectl..."

mkdir -p "$HOME/.kube"

sudo cp /etc/rancher/k3s/k3s.yaml "$HOME/.kube/config"

sudo chown "$(id -u):$(id -g)" "$HOME/.kube/config"

chmod 600 "$HOME/.kube/config"

# 5. Enable K3s
sudo systemctl enable k3s
sudo systemctl start k3s

# 6. Wait for Kubernetes
echo "Waiting for Kubernetes cluster..."

until kubectl get nodes >/dev/null 2>&1; do
    sleep 5
done

# 7. Verify installation
echo "===================================="
echo " Installation completed!"
echo "===================================="

sudo k3s --version

kubectl version --client

kubectl get nodes

kubectl get pods -A
