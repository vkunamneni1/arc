# ═══════════════════════════════════════════════════════════════════════════
# A.R.C. - Autonomous Resilient Circuit
# Development Makefile
# ═══════════════════════════════════════════════════════════════════════════

.PHONY: all build test clean run dev setup help

# Colors
GREEN  := \033[0;32m
YELLOW := \033[0;33m
CYAN   := \033[0;36m
RESET  := \033[0m

# ═══════════════════════════════════════════════════════════════════════════
# MAIN TARGETS
# ═══════════════════════════════════════════════════════════════════════════

all: build

help: ## Show this help message
	@echo "$(CYAN)╔═══════════════════════════════════════════════════════════════╗$(RESET)"
	@echo "$(CYAN)║          A.R.C. - Autonomous Resilient Circuit                ║$(RESET)"
	@echo "$(CYAN)║          Development Commands                                 ║$(RESET)"
	@echo "$(CYAN)╚═══════════════════════════════════════════════════════════════╝$(RESET)"
	@echo ""
	@grep -E '^[a-zA-Z_-]+:.*?## .*$$' $(MAKEFILE_LIST) | sort | awk 'BEGIN {FS = ":.*?## "}; {printf "$(GREEN)%-20s$(RESET) %s\n", $$1, $$2}'

# ═══════════════════════════════════════════════════════════════════════════
# SETUP
# ═══════════════════════════════════════════════════════════════════════════

setup: setup-rust setup-python setup-flutter setup-contracts ## Set up all development environments
	@echo "$(GREEN)✓ All environments set up$(RESET)"

setup-rust: ## Set up Rust environment
	@echo "$(CYAN)Setting up Rust protocol...$(RESET)"
	cd protocol && cargo build --release
	cd protocol && maturin develop --release

setup-python: ## Set up Python environment
	@echo "$(CYAN)Setting up Python backend...$(RESET)"
	cd backend && python -m venv venv
	cd backend && . venv/bin/activate && pip install -r requirements.txt
	cd backend && cp .env.example .env 2>/dev/null || true

setup-flutter: ## Set up Flutter environment
	@echo "$(CYAN)Setting up Flutter mobile...$(RESET)"
	cd mobile && flutter pub get

setup-contracts: ## Set up Cairo contracts
	@echo "$(CYAN)Setting up Cairo contracts...$(RESET)"
	cd contracts && scarb build

# ═══════════════════════════════════════════════════════════════════════════
# BUILD
# ═══════════════════════════════════════════════════════════════════════════

build: build-rust build-backend build-mobile build-contracts ## Build all components
	@echo "$(GREEN)✓ All components built$(RESET)"

build-rust: ## Build Rust protocol
	@echo "$(CYAN)Building Rust protocol...$(RESET)"
	cd protocol && cargo build --release

build-backend: ## Build Python backend
	@echo "$(CYAN)Building Python backend...$(RESET)"
	cd backend && python -m py_compile app/main.py

build-mobile: ## Build Flutter mobile app
	@echo "$(CYAN)Building Flutter mobile...$(RESET)"
	cd mobile && flutter build apk --debug

build-contracts: ## Build Cairo contracts
	@echo "$(CYAN)Building Cairo contracts...$(RESET)"
	cd contracts && scarb build

# ═══════════════════════════════════════════════════════════════════════════
# TEST
# ═══════════════════════════════════════════════════════════════════════════

test: test-rust test-backend test-mobile test-contracts ## Run all tests
	@echo "$(GREEN)✓ All tests passed$(RESET)"

test-rust: ## Run Rust tests
	@echo "$(CYAN)Testing Rust protocol...$(RESET)"
	cd protocol && cargo test

test-backend: ## Run Python backend tests
	@echo "$(CYAN)Testing Python backend...$(RESET)"
	cd backend && pytest -v

test-mobile: ## Run Flutter tests
	@echo "$(CYAN)Testing Flutter mobile...$(RESET)"
	cd mobile && flutter test

test-contracts: ## Run Cairo contract tests
	@echo "$(CYAN)Testing Cairo contracts...$(RESET)"
	cd contracts && scarb test

# ═══════════════════════════════════════════════════════════════════════════
# RUN
# ═══════════════════════════════════════════════════════════════════════════

run: docker-up run-backend ## Start the full stack
	@echo "$(GREEN)✓ A.R.C. is running$(RESET)"

run-backend: ## Run Python backend server
	@echo "$(CYAN)Starting backend server...$(RESET)"
	cd backend && uvicorn app.main:app --host 0.0.0.0 --port 8000 --reload

run-mobile: ## Run Flutter mobile app
	@echo "$(CYAN)Starting Flutter app...$(RESET)"
	cd mobile && flutter run

run-mobile-web: ## Run Flutter web app
	@echo "$(CYAN)Starting Flutter web...$(RESET)"
	cd mobile && flutter run -d chrome

# ═══════════════════════════════════════════════════════════════════════════
# DOCKER
# ═══════════════════════════════════════════════════════════════════════════

docker-up: ## Start Docker services
	@echo "$(CYAN)Starting Docker services...$(RESET)"
	docker-compose up -d

docker-down: ## Stop Docker services
	@echo "$(CYAN)Stopping Docker services...$(RESET)"
	docker-compose down

docker-logs: ## View Docker logs
	docker-compose logs -f

docker-build: ## Build Docker images
	@echo "$(CYAN)Building Docker images...$(RESET)"
	docker-compose build

docker-clean: ## Remove Docker volumes
	@echo "$(YELLOW)Removing Docker volumes...$(RESET)"
	docker-compose down -v

# ═══════════════════════════════════════════════════════════════════════════
# DEVELOPMENT
# ═══════════════════════════════════════════════════════════════════════════

dev: docker-up ## Start development environment
	@echo "$(CYAN)Starting development environment...$(RESET)"
	@echo "$(GREEN)Services running:$(RESET)"
	@echo "  • PostgreSQL: localhost:5432"
	@echo "  • TimescaleDB: localhost:5433"
	@echo "  • Redis: localhost:6379"
	@echo "  • Grafana: http://localhost:3000"
	@echo "  • MQTT: localhost:1883"
	@echo "  • StarkNet: http://localhost:5050"
	@echo ""
	@echo "$(YELLOW)Run 'make run-backend' in another terminal to start the API$(RESET)"

lint: lint-rust lint-python lint-flutter ## Run all linters
	@echo "$(GREEN)✓ All linters passed$(RESET)"

lint-rust: ## Run Rust linter
	cd protocol && cargo clippy -- -D warnings

lint-python: ## Run Python linter
	cd backend && ruff check .

lint-flutter: ## Run Flutter analyzer
	cd mobile && flutter analyze

format: format-rust format-python format-flutter ## Format all code
	@echo "$(GREEN)✓ All code formatted$(RESET)"

format-rust: ## Format Rust code
	cd protocol && cargo fmt

format-python: ## Format Python code
	cd backend && black . && isort .

format-flutter: ## Format Flutter code
	cd mobile && dart format .

# ═══════════════════════════════════════════════════════════════════════════
# DATABASE
# ═══════════════════════════════════════════════════════════════════════════

db-init: ## Initialize databases
	@echo "$(CYAN)Initializing databases...$(RESET)"
	docker exec -i arc-postgres psql -U arc -d arc < backend/db/init.sql
	docker exec -i arc-timescaledb psql -U arc -d arc_telemetry < backend/db/timescale_init.sql
	@echo "$(GREEN)✓ Databases initialized$(RESET)"

db-migrate: ## Run database migrations
	@echo "$(CYAN)Running migrations...$(RESET)"
	cd backend && alembic upgrade head

db-reset: ## Reset databases
	@echo "$(YELLOW)Resetting databases...$(RESET)"
	docker-compose down -v
	docker-compose up -d postgres timescaledb
	sleep 5
	$(MAKE) db-init

# ═══════════════════════════════════════════════════════════════════════════
# STARKNET / ZK
# ═══════════════════════════════════════════════════════════════════════════

zk-deploy-devnet: ## Deploy ZK contracts to devnet
	@echo "$(CYAN)Deploying to StarkNet devnet...$(RESET)"
	cd contracts && starkli deploy \
		--rpc http://localhost:5050 \
		target/dev/arc_contracts_EnergyAttestation.contract_class.json

zk-declare: ## Declare contract classes
	@echo "$(CYAN)Declaring contract classes...$(RESET)"
	cd contracts && starkli declare \
		--rpc http://localhost:5050 \
		target/dev/arc_contracts_EnergyAttestation.contract_class.json

# ═══════════════════════════════════════════════════════════════════════════
# DOCUMENTATION
# ═══════════════════════════════════════════════════════════════════════════

docs: docs-rust docs-python ## Generate all documentation
	@echo "$(GREEN)✓ Documentation generated$(RESET)"

docs-rust: ## Generate Rust documentation
	cd protocol && cargo doc --no-deps --open

docs-python: ## Generate Python documentation
	cd backend && pdoc --html --output-dir docs app

# ═══════════════════════════════════════════════════════════════════════════
# CLEAN
# ═══════════════════════════════════════════════════════════════════════════

clean: clean-rust clean-python clean-flutter clean-contracts ## Clean all build artifacts
	@echo "$(GREEN)✓ All artifacts cleaned$(RESET)"

clean-rust: ## Clean Rust artifacts
	cd protocol && cargo clean

clean-python: ## Clean Python artifacts
	cd backend && find . -type d -name __pycache__ -exec rm -rf {} + 2>/dev/null || true
	cd backend && find . -type f -name "*.pyc" -delete 2>/dev/null || true
	cd backend && rm -rf .pytest_cache htmlcov .coverage

clean-flutter: ## Clean Flutter artifacts
	cd mobile && flutter clean

clean-contracts: ## Clean Cairo artifacts
	cd contracts && rm -rf target

clean-docker: ## Clean Docker resources
	docker system prune -f
