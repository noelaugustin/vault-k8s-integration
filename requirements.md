1. two kind clusters.
2. one vault instance with local storage. 
3. both clusters and pods in it should be able to access vault.
4. vault needs to be able to access k8s clusters' api servers
5. register each cluster as an oidc provider in vault
6. vault needs to have a path called persona, and persona/<namespace-name>/<service-account-name> should have a secret path where there are multiple secrets stored and anyone can be accessed by the server. This is automated for all namespace-name/service-account-name combinations
7. All this needs to be done with terraform(cluster/ vault/ policies)
8. Create a pod in two namespaces, which uses the k8s auth method to authenticate with vault and access the secrets stored in the persona path. It should also try to access the other secret and fail.  This is the acceptance criteria

