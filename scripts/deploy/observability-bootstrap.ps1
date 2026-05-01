Param(
  [Parameter(Mandatory=$true)][string]$ClusterName,
  [Parameter(Mandatory=$true)][string]$Region
)

$ErrorActionPreference = "Stop"

aws eks update-kubeconfig --name $ClusterName --region $Region | Out-Null
kubectl apply -f "k8s/namespaces/namespaces.yaml"

helm repo add prometheus-community https://prometheus-community.github.io/helm-charts | Out-Null
helm upgrade --install kube-prometheus-stack prometheus-community/kube-prometheus-stack `
  --namespace ecom-observability --create-namespace `
  -f "k8s/platform/observability/values-kube-prometheus-stack.yaml"

helm repo add jaegertracing https://jaegertracing.github.io/helm-charts | Out-Null
helm upgrade --install jaeger jaegertracing/jaeger `
  --namespace ecom-observability --create-namespace `
  -f "k8s/platform/observability/values-jaeger.yaml"

kubectl apply -f "k8s/platform/observability/alerts/slo-burnrate.yaml"

Write-Host "Observability bootstrap complete ($ClusterName / $Region)"

