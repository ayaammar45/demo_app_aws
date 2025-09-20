#!/bin/bash

detailed_api_test() {
  echo "=== DETAILED API TESTING ==="

  # Use ~/bin/kubectl for the correct kubectl path
  APP_ALB_URL=$(~/bin/kubectl get ingress microservices-ingress -n microservices -o jsonpath='{.status.loadBalancer.ingress[0].hostname}' 2>/dev/null)

  if [ -z "$APP_ALB_URL" ]; then
    echo "Application ALB not ready"
    return 1
  fi

  echo "Testing against: $APP_ALB_URL"
  echo

  # Test health endpoint with details
  echo "--- Health Endpoint ---"
  curl -s "http://$APP_ALB_URL/health" | jq . 2>/dev/null || curl -s "http://$APP_ALB_URL/health"
  echo

  # Test root endpoint with details
  echo "--- Root Endpoint ---"
  curl -s "http://$APP_ALB_URL/" | jq . 2>/dev/null || curl -s "http://$APP_ALB_URL/"
  echo

  # Test users endpoint
  echo "--- Users API ---"
  curl -s "http://$APP_ALB_URL/users" | jq . 2>/dev/null || curl -s "http://$APP_ALB_URL/users"
  echo

  # Test products endpoint
  echo "--- Products API ---"
  curl -s "http://$APP_ALB_URL/products" | jq . 2>/dev/null || curl -s "http://$APP_ALB_URL/products"
  echo

  # Test specific user
  echo "--- Specific User (ID: 1) ---"
  curl -s "http://$APP_ALB_URL/users/1" | jq . 2>/dev/null || curl -s "http://$APP_ALB_URL/users/1"
  echo

  # Test specific product
  echo "--- Specific Product (ID: 1) ---"
  curl -s "http://$APP_ALB_URL/products/1" | jq . 2>/dev/null || curl -s "http://$APP_ALB_URL/products/1"
  echo

  # Test metrics (first 20 lines)
  echo "--- Metrics Sample ---"
  curl -s "http://$APP_ALB_URL/metrics" | head -20
  echo "... (truncated)"
  echo
}

# Call the function
detailed_api_test