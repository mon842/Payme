# PayFlow Quick Start Guide

This guide will get you up and running with PayFlow in under 10 minutes.

## Prerequisites

Before starting, ensure you have:
- ✅ Rust 1.70+ installed ([rustup.rs](https://rustup.rs))
- ✅ Docker & Docker Compose (for local databases)
- ✅ Git

Check your installation:
```bash
rustc --version
cargo --version
docker --version
```

## Step 1: Clone the Project

```bash
# If you haven't already
cd /path/to/your/projects
# Project is already set up at /home/claude/payflow
```

## Step 2: Set Up Environment

```bash
# Copy environment template
cp .env.example .env

# Edit with your settings (optional for now)
# For quick start, defaults will work with Docker
```

## Step 3: Start Dependencies

Start PostgreSQL and Redis using Docker Compose:

```bash
# Start databases in background
docker-compose up -d postgres redis

# Check they're running
docker-compose ps
```

Expected output:
```
NAME                 STATUS              PORTS
payflow_postgres     Up 10 seconds       0.0.0.0:5432->5432/tcp
payflow_redis        Up 10 seconds       0.0.0.0:6379->6379/tcp
```

## Step 4: Set Up Database

Install sqlx-cli (one-time):
```bash
cargo install sqlx-cli --no-default-features --features postgres
```

Create database and run migrations:
```bash
# Create database
sqlx database create

# Run migrations (we'll create these next)
sqlx migrate run
```

## Step 5: Build & Run

```bash
# Build the project (first time will take a few minutes)
cargo build

# Run the server
cargo run
```

You should see:
```
🚀 PayFlow server starting on 0.0.0.0:3000
```

## Step 6: Test the API

In a new terminal, test the health endpoint:

```bash
curl http://localhost:3000/health
```

Expected response:
```json
{
  "status": "healthy",
  "service": "payflow",
  "version": "0.1.0"
}
```

Test creating a payment:
```bash
curl -X POST http://localhost:3000/v1/payments \
  -H "Content-Type: application/json" \
  -d '{
    "amount": 2999,
    "currency": "INR",
    "customer_email": "test@example.com",
    "order_id": "ORDER_001"
  }'
```

Expected response:
```json
{
  "payment_id": "550e8400-e29b-41d4-a716-446655440000",
  "status": "pending",
  "message": "Payment created successfully"
}
```

## Step 7: Development Workflow

### Hot Reload (Recommended)

Install cargo-watch for auto-recompilation:
```bash
cargo install cargo-watch
```

Run with hot reload:
```bash
cargo watch -x run
```

Now any code changes will automatically restart the server!

### Running Tests

```bash
# Run all tests
cargo test

# Run with output
cargo test -- --nocapture

# Run specific test
cargo test test_payment_creation
```

### Code Quality

```bash
# Format code
cargo fmt

# Run linter
cargo clippy

# Check without building
cargo check
```

## Next Steps

Now that you have the basic setup running, here's what to build next:

### Phase 1: Database Schema (Start Here!)

Create your first migration:
```bash
sqlx migrate add create_payments_table
```

This creates a file in `migrations/` - edit it with the payments table schema.

### Phase 2: Domain Models

Create `src/domain/payment.rs` with:
- Payment struct
- PaymentStatus enum
- Business logic

### Phase 3: Database Integration

- Set up SQLx connection pool
- Implement CRUD operations
- Add error handling

### Phase 4: Payment Provider Integration

Start with Stripe:
1. Sign up for Stripe test account
2. Get test API key
3. Implement `StripeProvider`

### Phase 5: Advanced Features

- Idempotency with Redis
- Webhook handling
- Fraud detection
- Multi-provider routing

## Useful Commands

```bash
# Build for production
cargo build --release

# Check dependencies
cargo tree

# Update dependencies
cargo update

# Clean build artifacts
cargo clean

# Generate documentation
cargo doc --open

# Run benchmarks
cargo bench
```

## Using Makefile

We've included a Makefile for common tasks:

```bash
make help          # Show all available commands
make dev           # Run with hot reload
make test          # Run tests
make db-migrate    # Run migrations
make docker-build  # Build Docker image
```

## Troubleshooting

### Database Connection Failed
```bash
# Check if PostgreSQL is running
docker-compose ps

# Check logs
docker-compose logs postgres

# Restart database
docker-compose restart postgres
```

### Port Already in Use
```bash
# Find process using port 3000
lsof -i :3000

# Kill process
kill -9 <PID>

# Or change port in .env
PORT=8080
```

### Rust Compilation Errors
```bash
# Update Rust
rustup update

# Clean and rebuild
cargo clean
cargo build
```

### SQLx Compile-Time Verification Fails
```bash
# Make sure DATABASE_URL is set
echo $DATABASE_URL

# Prepare sqlx for offline mode
cargo sqlx prepare
```

## Project Structure Reminder

```
payflow/
├── src/
│   ├── main.rs              # ← Start here
│   ├── api/                 # HTTP handlers
│   ├── domain/              # Business logic (payments, fraud)
│   ├── infrastructure/      # Database, Redis, providers
│   └── utils/               # Helper functions
├── migrations/              # SQL migrations
├── tests/                   # Integration tests
├── Cargo.toml              # Dependencies
└── docker-compose.yml      # Local dev environment
```

## Resources

- [Rust Book](https://doc.rust-lang.org/book/)
- [Axum Documentation](https://docs.rs/axum/)
- [SQLx Guide](https://github.com/launchbadge/sqlx)
- [Stripe API Docs](https://stripe.com/docs/api)
- [PayFlow Architecture](./ARCHITECTURE.md)

## Getting Help

If you get stuck:
1. Check the [Architecture docs](./ARCHITECTURE.md)
2. Look at the Rust compiler errors (they're very helpful!)
3. Search for Axum/SQLx examples on GitHub
4. Ask specific questions with error messages

Happy coding! 🚀
