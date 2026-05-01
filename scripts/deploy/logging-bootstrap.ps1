Param(
  [Parameter(Mandatory=$true)][string]$ClusterName,
  [Parameter(Mandatory=$true)][string]$Region
)

$ErrorActionPreference = "Stop"

aws eks update-kubeconfig --name $ClusterName --region $Region | Out-Null
kubectl apply -f "k8s/namespaces/namespaces.yaml"

helm repo add fluent https://fluent.github.io/helm-charts | Out-Null
helm upgrade --install fluent-bit fluent/fluent-bit `
  --namespace ecom-observability --create-namespace `
  -f "k8s/platform/logging/values-fluent-bit.yaml"

Write-Host "Logging bootstrap complete ($ClusterName / $Region)"

