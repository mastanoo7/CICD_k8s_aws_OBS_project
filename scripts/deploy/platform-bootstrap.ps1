Param(
  [Parameter(Mandatory=$true)][string]$ClusterName,
  [Parameter(Mandatory=$true)][string]$Region,
  [Parameter(Mandatory=$true)][string]$Env
)

$ErrorActionPreference = "Stop"

Write-Host "Configuring kubecontext for $ClusterName in $Region"
aws eks update-kubeconfig --name $ClusterName --region $Region | Out-Null

Write-Host "Creating namespaces"
kubectl apply -f "k8s/namespaces/namespaces.yaml"
kubectl apply -f "k8s/platform/ingress/nginx-ingress.yaml"

Write-Host "Installing ingress-nginx"
helm repo add ingress-nginx https://kubernetes.github.io/ingress-nginx | Out-Null
helm upgrade --install ingress-nginx ingress-nginx/ingress-nginx `
  --namespace ingress-nginx `
  --create-namespace `
  -f "k8s/platform/ingress/values-ingress-nginx.yaml"

Write-Host "Installing cert-manager"
helm repo add jetstack https://charts.jetstack.io | Out-Null
helm upgrade --install cert-manager jetstack/cert-manager `
  --namespace cert-manager `
  --create-namespace `
  -f "k8s/platform/cert-manager/values-cert-manager.yaml"

Write-Host "Installing external-dns (requires IRSA policy/role)"
helm repo add external-dns https://kubernetes-sigs.github.io/external-dns/ | Out-Null
helm upgrade --install external-dns external-dns/external-dns `
  --namespace ecom-platform `
  --create-namespace `
  -f "k8s/platform/external-dns/values-external-dns.yaml"

Write-Host "Installing Argo Rollouts (progressive delivery)"
helm repo add argo https://argoproj.github.io/argo-helm | Out-Null
helm upgrade --install argo-rollouts argo/argo-rollouts `
  --namespace ecom-platform `
  --create-namespace `
  -f "k8s/platform/rollouts/values-argo-rollouts.yaml"

Write-Host "Installing AWS Load Balancer Controller (recommended on EKS)"
$albValues = Get-Content "k8s/platform/aws-load-balancer-controller/values-aws-load-balancer-controller.yaml" -Raw
$albValues = $albValues.Replace("PLACEHOLDER_CLUSTER_NAME", $ClusterName).Replace("PLACEHOLDER_AWS_REGION", $Region)
$albTmp = New-TemporaryFile
Set-Content -Path $albTmp -Value $albValues

helm repo add eks https://aws.github.io/eks-charts | Out-Null
helm upgrade --install aws-load-balancer-controller eks/aws-load-balancer-controller `
  --namespace kube-system `
  -f $albTmp

Remove-Item $albTmp -Force

Write-Host "Installing metrics-server"
helm repo add metrics-server https://kubernetes-sigs.github.io/metrics-server/ | Out-Null
helm upgrade --install metrics-server metrics-server/metrics-server `
  --namespace kube-system `
  --set args="{--kubelet-insecure-tls,--kubelet-preferred-address-types=InternalIP}"

Write-Host "Installing cluster-autoscaler (requires IAM permissions on node role)"
$caValues = Get-Content "k8s/platform/autoscaling/cluster-autoscaler-values.yaml" -Raw
$caValues = $caValues.Replace("PLACEHOLDER_CLUSTER_NAME", $ClusterName).Replace("PLACEHOLDER_AWS_REGION", $Region)
$tmp = New-TemporaryFile
Set-Content -Path $tmp -Value $caValues

helm repo add autoscaler https://kubernetes.github.io/autoscaler | Out-Null
helm upgrade --install cluster-autoscaler autoscaler/cluster-autoscaler `
  --namespace kube-system `
  -f $tmp `
  --set rbac.serviceAccount.annotations."eks\.amazonaws\.com/role-arn"="REPLACE_WITH_IRSA_ROLE_ARN"

Remove-Item $tmp -Force

Write-Host "Platform bootstrap complete for $Env ($ClusterName / $Region)"

