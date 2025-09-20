#!/bin/bash

verify_monitoring() {
  echo "=== MONITORING VERIFICATION ==="

  # Use ~/bin/kubectl for the correct kubectl path
  MON_ALB_URL=$(~/bin/kubectl get ingress monitoring-ingress -n monitoring -o jsonpath='{.status.loadBalancer.ingress[0].hostname}' 2>/dev/null)

  if [ -z "$MON_ALB_URL" ]; then
    echo "Monitoring ALB not ready"
    return 1
  fi

  echo "Testing against: $MON_ALB_URL"
  echo

  # Test Grafana API
  echo "--- Grafana API Test ---"
  curl -u admin:admin123 -s "http://$MON_ALB_URL/grafana/api/health" | jq . 2>/dev/null || curl -u admin:admin123 -s "http://$MON_ALB_URL/grafana/api/health"
  echo

  # Test Grafana datasources
  echo "--- Grafana Datasources ---"
  curl -u admin:admin123 -s "http://$MON_ALB_URL/grafana/api/datasources" | jq . 2>/dev/null || curl -u admin:admin123 -s "http://$MON_ALB_URL/grafana/api/datasources"
  echo

  # Test Prometheus targets
  echo "--- Prometheus Targets ---"
  curl -s "http://$MON_ALB_URL/prometheus/api/v1/targets" | jq '.data.activeTargets[].labels' 2>/dev/null || echo "Could not retrieve Prometheus targets"
  echo

  # Test Prometheus query
  echo "--- Prometheus Query Test ---"
  curl -s "http://$MON_ALB_URL/prometheus/api/v1/query?query=up" | jq '.data.result[].metric' 2>/dev/null || echo "Could not query Prometheus"
  echo

  # Additional monitoring checks
  echo "--- Monitoring Pods Status ---"
  ~/bin/kubectl get pods -n monitoring
  echo

  echo "--- Target Group Health ---"
  # Check Grafana target health
  GRAFANA_TG_ARN=$(aws elbv2 describe-target-groups --query 'TargetGroups[?contains(TargetGroupName, `grafanas`)].TargetGroupArn' --output text)
  if [ -n "$GRAFANA_TG_ARN" ] && [ "$GRAFANA_TG_ARN" != "None" ]; then
    echo "Grafana Target Health:"
    aws elbv2 describe-target-health --target-group-arn $GRAFANA_TG_ARN --query 'TargetHealthDescriptions[*].{Target:Target.Id,Port:Target.Port,State:TargetHealth.State}' --output table
  fi

  # Check Prometheus target health
  PROMETHEUS_TG_ARN=$(aws elbv2 describe-target-groups --query 'TargetGroups[?contains(TargetGroupName, `promethe`)].TargetGroupArn' --output text)
  if [ -n "$PROMETHEUS_TG_ARN" ] && [ "$PROMETHEUS_TG_ARN" != "None" ]; then
    echo "Prometheus Target Health:"
    aws elbv2 describe-target-health --target-group-arn $PROMETHEUS_TG_ARN --query 'TargetHealthDescriptions[*].{Target:Target.Id,Port:Target.Port,State:TargetHealth.State}' --output table
  fi
}

# Call the function
verify_monitoring