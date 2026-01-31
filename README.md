# 🚀 PayFlow - Distributed Payment Processing System

A production-grade payment processing backend built in Rust, similar to Stripe's infrastructure. Handles payments, idempotency, retries, webhooks, fraud detection, and multi-connector routing.

## Features

- ✅ Multiple payment gateway integration (Stripe, Razorpay, PayPal)
- ✅ Idempotent payment processing
- ✅ Automatic retry with exponential backoff
- ✅ Circuit breaker pattern for failover
- ✅ Webhook processing and validation
- ✅ Fraud detection & risk scoring
- ✅ Smart payment routing
- ✅ Distributed tracing & metrics

## Tech Stack

- **Framework**: Axum (async web framework)
- **Runtime**: Tokio (async runtime)
- **Database**: PostgreSQL + SQLx
- **Cache**: Redis
- **Observability**: Tracing + Prometheus

## Project Structure

```
payflow/
├── src/
│   ├── main.rs              # Entry point
│   ├── api/                 # HTTP handlers
│   ├── domain/              # Business logic
│   │   ├── payment.rs       # Payment models
│   │   ├── idempotency.rs   # Idempotency logic
│   │   └── fraud.rs         # Fraud detection
│   ├── infrastructure/      # External integrations
│   │   ├── database.rs      # Database connection
│   │   ├── redis.rs         # Cache layer
│   │   └── providers/       # Payment providers
│   │       ├── stripe.rs
│   │       └── razorpay.rs
│   └── utils/               # Utilities
├── migrations/              # SQL migrations
└── tests/                   # Integration tests
```

## Setup

### Prerequisites

- Rust 1.70+
- PostgreSQL 14+
- Redis 7+

### Installation

1. Clone the repository
```bash
git clone <repo-url>
cd payflow
```

2. Set up environment variables
```bash
cp .env.example .env
# Edit .env with your configuration
```

3. Run database migrations
```bash
sqlx database create
sqlx migrate run
```

4. Build and run
```bash
cargo build --release
cargo run
```

The server will start on `http://localhost:3000`

## API Endpoints

### Health Check
```bash
GET /health
```

### Create Payment
```bash
POST /v1/payments
Content-Type: application/json

{
  "amount": 2999,
  "currency": "INR",
  "customer_email": "user@example.com",
  "order_id": "ORDER_123"
}
```

### Get Payment Status
```bash
GET /v1/payments/:id
```

### Refund Payment
```bash
POST /v1/payments/:id/refund
```

### Webhook Endpoint
```bash
POST /v1/webhooks/:provider
```

## Development Roadmap

- [x] Phase 1: Basic API setup
- [ ] Phase 2: Database integration
- [ ] Phase 3: Idempotency implementation
- [ ] Phase 4: Stripe integration
- [ ] Phase 5: Retry & circuit breaker
- [ ] Phase 6: Webhook processing
- [ ] Phase 7: Fraud detection
- [ ] Phase 8: Multi-connector routing
- [ ] Phase 9: Observability
- [ ] Phase 10: Production deployment

## Testing

```bash
# Run unit tests
cargo test

# Run integration tests
cargo test --test '*'

# Run with coverage
cargo tarpaulin
```

## Contributing

This is a learning/portfolio project. Feel free to explore and learn from the code!

## License

MIT
