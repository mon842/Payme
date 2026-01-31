# PayFlow Architecture

## System Overview

PayFlow is a distributed payment processing system that acts as an abstraction layer between client applications and payment gateways (Stripe, Razorpay, PayPal, etc.).

```
┌─────────────┐
│  E-commerce │
│    Apps     │
└──────┬──────┘
       │
       │ REST API
       ▼
┌─────────────────────────────────────┐
│         PayFlow Backend             │
│                                     │
│  ┌──────────┐     ┌──────────┐    │
│  │   API    │────▶│ Business │    │
│  │  Layer   │     │  Logic   │    │
│  └──────────┘     └─────┬────┘    │
│                          │          │
│  ┌──────────┐     ┌─────▼────┐    │
│  │  Redis   │     │ Postgres │    │
│  │  Cache   │     │  Database│    │
│  └──────────┘     └──────────┘    │
│                                     │
│  ┌────────────────────────────┐   │
│  │   Payment Providers        │   │
│  │  ┌──────┐  ┌──────┐       │   │
│  │  │Stripe│  │Razor │       │   │
│  │  │      │  │ pay  │       │   │
│  │  └──────┘  └──────┘       │   │
│  └────────────────────────────┘   │
└─────────────────────────────────────┘
       │
       │ Webhooks
       ▼
┌─────────────┐
│  Payment    │
│  Gateways   │
└─────────────┘
```

## Core Components

### 1. API Layer (`src/api/`)
- HTTP request handling
- Input validation
- Authentication & authorization
- Rate limiting
- Response formatting

### 2. Domain Layer (`src/domain/`)
**Payment Module**
- Payment lifecycle management
- State machine for payment status
- Business rules and validations

**Idempotency Module**
- Ensures duplicate requests return same result
- Uses Redis for fast lookups
- Database for persistence

**Fraud Detection Module**
- Risk scoring algorithm
- Velocity checks (payments per time window)
- Geographic risk analysis
- Amount anomaly detection
- Rule engine for auto-block/review

### 3. Infrastructure Layer (`src/infrastructure/`)
**Database**
- PostgreSQL for persistent storage
- Transaction management
- Connection pooling with SQLx

**Redis Cache**
- Idempotency key storage
- Rate limiting counters
- Session management
- Circuit breaker state

**Payment Providers**
- Abstract interface for all providers
- Stripe implementation
- Razorpay implementation
- PayPal implementation (future)

### 4. Background Jobs
- Webhook processing queue
- Retry failed payments
- Cleanup old records
- Generate reports

## Data Models

### Payment
```rust
struct Payment {
    id: Uuid,
    amount: i64,              // in smallest currency unit
    currency: String,         // ISO 4217 (USD, INR, EUR)
    status: PaymentStatus,    // Pending, Processing, Succeeded, Failed
    provider: PaymentProvider,// Stripe, Razorpay, etc.
    provider_payment_id: Option<String>,
    customer_email: String,
    order_id: String,
    idempotency_key: String,
    metadata: Option<Value>,  // JSON field
    created_at: DateTime<Utc>,
    updated_at: DateTime<Utc>,
}

enum PaymentStatus {
    Pending,
    Processing,
    RequiresAction,  // 3DS authentication
    Succeeded,
    Failed,
    Refunded,
    Canceled,
}
```

### Transaction Log
```rust
struct Transaction {
    id: Uuid,
    payment_id: Uuid,
    action: TransactionAction,  // Create, Retry, Refund
    provider: PaymentProvider,
    request_payload: Value,
    response_payload: Value,
    status_code: i32,
    error_message: Option<String>,
    created_at: DateTime<Utc>,
}
```

### Webhook Event
```rust
struct WebhookEvent {
    id: Uuid,
    provider: PaymentProvider,
    event_type: String,       // payment.succeeded, etc.
    payload: Value,
    signature: String,
    processed: bool,
    processed_at: Option<DateTime<Utc>>,
    received_at: DateTime<Utc>,
}
```

### Fraud Signal
```rust
struct FraudSignal {
    id: Uuid,
    payment_id: Uuid,
    risk_score: i32,          // 0-100
    flags: Vec<String>,       // ["high_velocity", "new_country"]
    recommendation: FraudAction, // Allow, Review, Block
    created_at: DateTime<Utc>,
}

enum FraudAction {
    Allow,
    Review,   // Manual review required
    Block,    // Auto-reject
}
```

## Key Workflows

### 1. Create Payment Flow
```
Client Request
    │
    ├─▶ Validate Input
    │
    ├─▶ Check Idempotency Key
    │   └─▶ If exists: Return cached response
    │
    ├─▶ Fraud Check
    │   └─▶ If high risk: Block or flag for review
    │
    ├─▶ Select Provider (Router)
    │   └─▶ Based on: success rate, geography, cost
    │
    ├─▶ Call Provider API
    │   └─▶ Retry on failure (3 attempts with backoff)
    │
    ├─▶ Save to Database
    │
    └─▶ Return Response
```

### 2. Webhook Processing Flow
```
Gateway Webhook
    │
    ├─▶ Verify Signature (HMAC)
    │
    ├─▶ Check if already processed (idempotency)
    │
    ├─▶ Parse Event
    │
    ├─▶ Update Payment Status
    │
    ├─▶ Trigger Customer Webhook
    │
    └─▶ Acknowledge (200 OK)
```

### 3. Multi-Provider Routing
```
Payment Request
    │
    ├─▶ Check Provider Health
    │   └─▶ Circuit breaker state
    │
    ├─▶ Calculate Success Rate
    │   └─▶ Last 1000 transactions
    │
    ├─▶ Geographic Routing
    │   └─▶ India → Razorpay
    │   └─▶ US/EU → Stripe
    │
    ├─▶ Cost Optimization
    │   └─▶ Compare transaction fees
    │
    └─▶ Select Best Provider
```

## Idempotency Strategy

**Goal**: Same request → Same response (even if retried)

**Implementation**:
1. Client sends `Idempotency-Key` header (UUID)
2. Server checks Redis cache
3. If found: Return cached response immediately
4. If not found:
   - Process request
   - Save response to Redis (24h TTL)
   - Save to database (permanent)
5. Return response

**Key Generation**: Client-side UUID v4

## Retry Strategy

**Exponential Backoff**:
```
Attempt 1: Immediate
Attempt 2: 1 second
Attempt 3: 2 seconds
Attempt 4: 4 seconds
Attempt 5: 8 seconds
Max: 3-5 retries
```

**Retry Conditions**:
- Network timeouts
- 5xx errors from provider
- Rate limit errors (after backoff)

**No Retry**:
- 4xx errors (invalid request)
- Insufficient funds
- Card declined

## Circuit Breaker

Prevents cascading failures when a provider is down.

**States**:
- **Closed**: Normal operation
- **Open**: Provider down, route to backup
- **Half-Open**: Testing if provider recovered

**Thresholds**:
- Open circuit: 50% failure rate over 100 requests
- Close circuit: 10 successful requests in half-open
- Timeout: 30 seconds before retry

## Security

### API Authentication
- Bearer token authentication
- JWT for user sessions
- API key rotation support

### Webhook Verification
- HMAC signature validation
- Timestamp validation (prevent replay)
- IP whitelist (optional)

### Data Encryption
- TLS 1.3 for all connections
- Encrypt sensitive data at rest
- PCI-DSS compliance considerations

### Rate Limiting
- Per API key: 100 requests/minute
- Per IP: 1000 requests/hour
- Sliding window algorithm

## Observability

### Metrics (Prometheus)
- `payments_total{status, provider}`
- `payment_duration_seconds{provider}`
- `fraud_signals_total{action}`
- `webhook_processing_duration`
- `provider_health{provider}`

### Tracing (OpenTelemetry)
- Distributed traces across services
- Span per operation
- Baggage for correlation IDs

### Logging
- Structured JSON logs
- Log levels: DEBUG, INFO, WARN, ERROR
- Correlation ID per request
- No sensitive data in logs

### Alerting
- Payment failure rate > 5%
- Provider downtime
- High fraud rate
- Database connection issues

## Scalability

### Horizontal Scaling
- Stateless API servers
- Load balancer (nginx/AWS ALB)
- Auto-scaling based on CPU/memory

### Database Scaling
- Read replicas for analytics
- Connection pooling
- Query optimization

### Caching Strategy
- Redis for hot data
- Cache aside pattern
- TTL-based expiration

### Async Processing
- Webhook processing in background
- Queue-based architecture (future: SQS/RabbitMQ)

## Deployment

**Environments**:
- Development (local)
- Staging (cloud)
- Production (cloud)

**Infrastructure**:
- AWS ECS / Kubernetes
- RDS for PostgreSQL
- ElastiCache for Redis
- CloudWatch for monitoring

**CI/CD**:
- GitHub Actions
- Automated tests
- Docker builds
- Blue-green deployment

## Future Enhancements

1. **Subscription Management**
   - Recurring payments
   - Dunning management

2. **Multi-Currency Support**
   - Real-time FX rates
   - Settlement optimization

3. **Advanced Fraud ML**
   - Machine learning models
   - Behavioral analysis

4. **Payout Support**
   - Marketplace splits
   - Vendor payouts

5. **Analytics Dashboard**
   - Real-time metrics
   - Revenue reports
   - Fraud insights
