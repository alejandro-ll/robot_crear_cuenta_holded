# ==========================================
# Makefile - Sistema de Control Robot KPI
# ==========================================

# Variables
DOCKER_COMPOSE = docker compose
CHROME_DATA = /home/operador/chrome-data-test
PORT_DOCKER = 9222
PORT_CHROME = 9333
IP_DOCKER_BRIDGE = 172.19.0.1

.PHONY: help up down update restart ps logs chrome-open robot-bridge chrome-kill clean-all

help: ## Muestra este menú de ayuda
	@echo "Comandos disponibles:"
	@grep -E '^[a-zA-Z_-]+:.*?## .*$$' $(MAKEFILE_LIST) | awk 'BEGIN {FS = ":.*?## "}; {printf "  \033[36m%-15s\033[0m %s\n", $$1, $$2}'

# --- Gestión de Infraestructura (n8n, API, Minio) ---

up: ## Levanta contenedores sin tocar nada más
	@echo "🚀 Iniciando n8n y servicios..."
	$(DOCKER_COMPOSE) up -d

update: ## Aplica cambios del docker-compose.yml sin borrar volúmenes
	@echo "🔄 Actualizando configuración de contenedores..."
	$(DOCKER_COMPOSE) up -d --remove-orphans

down: ## Apaga los contenedores (mantiene datos)
	@echo "🛑 Deteniendo servicios..."
	$(DOCKER_COMPOSE) down

restart: ## Reinicio rápido (down + up) sin borrar datos
	$(DOCKER_COMPOSE) down && $(DOCKER_COMPOSE) up -d

ps: ## Estado de los contenedores
	$(DOCKER_COMPOSE) ps

logs: ## Ver logs de n8n
	$(DOCKER_COMPOSE) logs -f n8n

# --- Control del Robot (Chrome + Puente) ---

chrome-open: ## Abre Chrome en el puerto 9333 (Debug Mode)
	@echo "🌐 Abriendo Chrome Visual en puerto $(PORT_CHROME) en PRIMER PLANO..."
	google-chrome --remote-debugging-port=$(PORT_CHROME) --user-data-dir="$(CHROME_DATA)" --remote-debugging-address=127.0.0.1

robot-bridge: ## Levanta el puente Socat (9222 -> 9333)
	@echo "🌉 Creando puente: Docker($(IP_DOCKER_BRIDGE):$(PORT_DOCKER)) -> Chrome($(PORT_CHROME))"
	@echo "⚠️  Nota: Esta terminal se quedará bloqueada manteniendo el puente."
	sudo apt update && sudo apt install socat -y
	socat TCP-LISTEN:$(PORT_DOCKER),bind=$(IP_DOCKER_BRIDGE),fork,reuseaddr TCP:127.0.0.1:$(PORT_CHROME)

chrome-kill: ## Mata procesos de Chrome y limpia el candado de sesión
	@echo "🧹 Limpiando procesos de Chrome y Socat..."
	-sudo killall -9 chrome google-chrome socat node
	rm -f $(CHROME_DATA)/SingletonLock

# --- Limpieza Profunda ---

clean-all: ## BORRA TODO: Contenedores, Imágenes y VOLÚMENES (⚠️ Cuidado)
	@echo "⚠️  BORRADO TOTAL DE DATOS..."
	$(DOCKER_COMPOSE) down -v
	docker system prune -a -f
