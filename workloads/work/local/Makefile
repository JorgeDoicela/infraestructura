.PHONY: dev-up dev-down dev-restart dev-logs dev-ps dev-clean help

COMPOSE_FILE := docker-compose.local.yml
PROFILE ?= full
PROFILE_FLAGS := $(foreach p,$(PROFILE),--profile $(p))

help:
	@echo "Comandos disponibles para la pila de desarrollo local:"
	@echo "  make dev-up                         - Inicia todos los servicios (perfil: full)"
	@echo "  make dev-up PROFILE=core            - Inicia solo PostgreSQL 18 + Valkey 9.0"
	@echo "  make dev-up PROFILE='core storage'  - Combina perfiles (core, messaging, storage, mail, full)"
	@echo "  make dev-down                       - Detiene todos los servicios sin eliminar volumenes"
	@echo "  make dev-restart                    - Reinicia los servicios del perfil activo"
	@echo "  make dev-logs                       - Muestra y sigue los logs en tiempo real"
	@echo "  make dev-ps                         - Muestra el estado y puertos de los contenedores"
	@echo "  make dev-clean                      - DETIENE y ELIMINA contenedores y volumenes de datos"

dev-up:
	@if [ ! -f .env ]; then cp .env.example .env && echo "Archivo .env generado a partir de .env.example"; fi
	docker compose -f $(COMPOSE_FILE) $(PROFILE_FLAGS) up -d

dev-down:
	docker compose -f $(COMPOSE_FILE) --profile "*" down

dev-restart:
	docker compose -f $(COMPOSE_FILE) $(PROFILE_FLAGS) restart

dev-logs:
	docker compose -f $(COMPOSE_FILE) $(PROFILE_FLAGS) logs -f

dev-ps:
	docker compose -f $(COMPOSE_FILE) --profile "*" ps

dev-clean:
	docker compose -f $(COMPOSE_FILE) --profile "*" down -v
