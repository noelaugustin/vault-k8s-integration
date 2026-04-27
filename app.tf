# Populate secrets in vault for the test personas
resource "vault_kv_secret_v2" "ns_a_sa_secret" {
  depends_on = [vault_mount.persona]
  mount      = vault_mount.persona.path
  name       = "ns-a/test-sa/secret1"
  data_json  = jsonencode({
    "secret_value" = "hello-from-ns-a"
  })
}

resource "vault_kv_secret_v2" "ns_b_sa_secret" {
  depends_on = [vault_mount.persona]
  mount      = vault_mount.persona.path
  name       = "ns-b/test-sa/secret1"
  data_json  = jsonencode({
    "secret_value" = "hello-from-ns-b"
  })
}

# Namespace a
resource "kubernetes_namespace" "ns_a" {
  provider = kubernetes.cluster1
  metadata { name = "ns-a" }
}

resource "kubernetes_service_account" "ns_a_sa" {
  provider = kubernetes.cluster1
  metadata {
    name      = "test-sa"
    namespace = kubernetes_namespace.ns_a.metadata[0].name
  }
}

resource "kubernetes_pod" "test_pod_a" {
  provider = kubernetes.cluster1
  metadata {
    name      = "vault-test-pod"
    namespace = kubernetes_namespace.ns_a.metadata[0].name
  }

  spec {
    service_account_name = kubernetes_service_account.ns_a_sa.metadata[0].name
    container {
      name    = "test"
      image   = "alpine"
      command = ["/bin/sh", "-c"]
      args = [
        <<-EOF
        apk add curl jq
        echo "Authenticating to Vault at http://vault:8200"
        
        SA_TOKEN=$(cat /var/run/secrets/kubernetes.io/serviceaccount/token)
        
        # Login
        VAULT_LOGIN_RESPONSE=$(curl -s --request POST --data '{"jwt": "'"$SA_TOKEN"'", "role": "persona-role"}' http://vault:8200/v1/auth/oidc-cluster1/login)
        VAULT_TOKEN=$(echo $VAULT_LOGIN_RESPONSE | jq -r .auth.client_token)
        
        echo ""
        echo "Attempting to read OWN secret (ns-a/test-sa/secret1)..."
        curl -s -H "X-Vault-Token: $VAULT_TOKEN" http://vault:8200/v1/persona/data/ns-a/test-sa/secret1 | jq .
        
        echo ""
        echo "Attempting to read OTHER secret (ns-b/test-sa/secret1)..."
        curl -s -H "X-Vault-Token: $VAULT_TOKEN" http://vault:8200/v1/persona/data/ns-b/test-sa/secret1 | jq .
        
        # Idle so pod doesn't crashloop
        sleep 3600
        EOF
      ]
    }
  }
}

# Namespace b
resource "kubernetes_namespace" "ns_b" {
  provider = kubernetes.cluster1
  metadata { name = "ns-b" }
}

resource "kubernetes_service_account" "ns_b_sa" {
  provider = kubernetes.cluster1
  metadata {
    name      = "test-sa"
    namespace = kubernetes_namespace.ns_b.metadata[0].name
  }
}

resource "kubernetes_pod" "test_pod_b" {
  provider = kubernetes.cluster1
  metadata {
    name      = "vault-test-pod"
    namespace = kubernetes_namespace.ns_b.metadata[0].name
  }

  spec {
    service_account_name = kubernetes_service_account.ns_b_sa.metadata[0].name
    container {
      name    = "test"
      image   = "alpine"
      command = ["/bin/sh", "-c"]
      args = [
        <<-EOF
        apk add curl jq
        echo "Authenticating to Vault at http://vault:8200"
        
        SA_TOKEN=$(cat /var/run/secrets/kubernetes.io/serviceaccount/token)
        
        # Login
        VAULT_LOGIN_RESPONSE=$(curl -s --request POST --data '{"jwt": "'"$SA_TOKEN"'", "role": "persona-role"}' http://vault:8200/v1/auth/oidc-cluster1/login)
        VAULT_TOKEN=$(echo $VAULT_LOGIN_RESPONSE | jq -r .auth.client_token)
        
        echo ""
        echo "Attempting to read OWN secret (ns-b/test-sa/secret1)..."
        curl -s -H "X-Vault-Token: $VAULT_TOKEN" http://vault:8200/v1/persona/data/ns-b/test-sa/secret1 | jq .
        
        echo ""
        echo "Attempting to read OTHER secret (ns-a/test-sa/secret1)..."
        curl -s -H "X-Vault-Token: $VAULT_TOKEN" http://vault:8200/v1/persona/data/ns-a/test-sa/secret1 | jq .
        
        # Idle so pod doesn't crashloop
        sleep 3600
        EOF
      ]
    }
  }
}
