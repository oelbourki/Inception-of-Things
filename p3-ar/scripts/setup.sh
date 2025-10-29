echo "\033[0;32m======== Install prerequisites ========\033[0m"
# Check and install ArgoCD CLI if not present
if ! command -v argocd &> /dev/null; then
	echo "Installing ArgoCD CLI for Ubuntu..."
	curl -sSL -o argocd-linux-amd64 https://github.com/argoproj/argo-cd/releases/latest/download/argocd-linux-amd64
	sudo install -m 555 argocd-linux-amd64 /usr/local/bin/argocd
	rm argocd-linux-amd64
	echo "ArgoCD CLI installed"
else
	echo "ArgoCD CLI already installed"
fi

# Check and install xsel for clipboard functionality if not present
if ! command -v xsel &> /dev/null; then
	echo "Installing xsel for clipboard support..."
	sudo apt-get update && sudo apt-get install -y xsel
fi

echo "\033[0;32m======== K3D setup - Create kubernetes cluster on local machine ========\033[0m"
k3d cluster create p3
if [ $? -eq 1 ]
then
  echo "An error occured when creating the cluster."
	echo "The cluster probably already exists."
	read -p 'Do you want us to delete and restart the cluster? (y/n): ' input
	if [ $input = 'y' ]; then
		echo "We will delete the cluster for you."
		k3d cluster delete p3
		echo "Now we will restart the cluster for you."
		./scripts/setup.sh
		exit 0
	fi
	exit 1
fi
kubectl cluster-info

echo "\033[0;32m======== Kubernetes namespaces setup ========\033[0m"
kubectl create namespace argocd
kubectl create namespace dev
kubectl get namespace

echo "\033[0;32m======== Argo CD setup - Allow the creation of a CI/CD pipeline around kubernetes application ========\033[0m"
kubectl apply -n argocd -f https://raw.githubusercontent.com/argoproj/argo-cd/stable/manifests/install.yaml
./scripts/launch.sh 'called_from_setup'
exit 0
