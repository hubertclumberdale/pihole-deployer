SHELL := /bin/bash

# Default target
.PHONY: help
help:
	@echo "Available commands:"
	@echo "  make chmod	   -> Make bootstrap.sh and cleanup.sh executable"
	@echo "  make bootstrap   -> Run bootstrap.sh to setup Pi-hole stack"
	@echo "  make cleanup	 -> Run cleanup.sh to reset the Pi"
	@echo "  make all	 -> chmod + bootstrap"
	@echo "  make dev	 -> Run Docker Compose with development settings"

.PHONY: chmod
chmod:
	chmod +x scripts/bootstrap.sh scripts/cleanup.sh

.PHONY: bootstrap
bootstrap: chmod
	@echo "Select Docker Compose profiles to enable:"
	@echo "1) Default (Pi-hole only)"
	@echo "2) Monitoring (Pi-hole + Dozzle)"
	@echo "3) VPN (Pi-hole + WireGuard)"
	@echo "4) Full stack (Pi-hole + Dozzle + WireGuard)"
	@echo "5) Custom (enter profiles manually)"
	@echo ""
	@read -p "Enter your choice (1-5): " choice; \
	case $$choice in \
	1) \
	echo "Starting Pi-hole only..."; \
	COMPOSE_PROFILES="" ./scripts/bootstrap.sh ;; \
	2) \
	echo "Starting Pi-hole with monitoring..."; \
	COMPOSE_PROFILES="monitoring" ./scripts/bootstrap.sh ;; \
	3) \
	echo "Starting Pi-hole with VPN..."; \
	COMPOSE_PROFILES="vpn" ./scripts/bootstrap.sh ;; \
	4) \
	echo "Starting full stack..."; \
	COMPOSE_PROFILES="monitoring,vpn" ./scripts/bootstrap.sh ;; \
	5) \
	read -p "Enter profiles (comma-separated): " profiles; \
	echo "Starting with profiles: $$profiles"; \
	COMPOSE_PROFILES="$$profiles" ./scripts/bootstrap.sh ;; \
	*) \
	echo "Invalid choice. Starting Pi-hole only..."; \
		COMPOSE_PROFILES="" ./scripts/bootstrap.sh ;; \
	esac

.PHONY: cleanup
cleanup: chmod
	./scripts/cleanup.sh

.PHONY: all
all: chmod bootstrap


.PHONY: dev
dev: chmod
	COMPOSE_PROFILES="monitoring,vpn" docker-compose up -d