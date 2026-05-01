module ecom/services/api-gateway

go 1.23

require (
  go.opentelemetry.io/contrib/instrumentation/net/http/otelhttp v0.58.0
  go.opentelemetry.io/otel v1.33.0
  go.opentelemetry.io/otel/exporters/otlp/otlptrace/otlptracehttp v1.33.0
  go.opentelemetry.io/otel/sdk v1.33.0
  go.opentelemetry.io/otel/trace v1.33.0
  github.com/prometheus/client_golang v1.20.5
)

