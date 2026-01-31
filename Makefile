.PHONY: help build run test clean dev migrate

help: ## Show this help message
	@echo 'Usage: make [target]'
	@echo ''
	@echo 'Available targets:'
	@awk 'BEGIN {FS = ":.*?## "} /^[a-zA-Z_-]+:.*?## / {printf "  %-15s %s\n", $$1, $$2}' $(MAKEFILE_LIST)

build: ## Build the project
	cargo build --release

dev: ## Run in development mode with hot reload
	cargo watch -x run

run: ## Run the application
	cargo run

test: ## Run tests
	cargo test

test-verbose: ## Run tests with output
	cargo test -- --nocapture

check: ## Check code without building
	cargo check

fmt: ## Format code
	cargo fmt

lint: ## Run clippy linter
	cargo clippy -- -D warnings

clean: ## Clean build artifacts
	cargo clean

docker-build: ## Build Docker image
	docker build -t payflow:latest .

docker-run: ## Run Docker container
	docker run -p 3000:3000 --env-file .env payflow:latest

db-create: ## Create database
	sqlx database create

db-migrate: ## Run database migrations
	sqlx migrate run

db-reset: ## Reset database (drop and recreate)
	sqlx database drop -y
	sqlx database create
	sqlx migrate run
