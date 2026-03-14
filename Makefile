.PHONY: start stop restart logs status shell clean setup update

COMPOSE = docker compose
CONTAINER = freeipa-server

## First-time setup: generate .env and docker-compose.yml
setup:
	@bash setup.sh

## Start the container (installs IPA on first run, ~5 min)
start:
	$(COMPOSE) up -d
	@echo "Follow progress with: make logs"

## Stop the container gracefully
stop:
	$(COMPOSE) stop

## Restart the container
restart:
	$(COMPOSE) restart

## Follow container logs (Ctrl-C to exit)
logs:
	$(COMPOSE) logs -f freeipa

## Show container status and IPA service health
status:
	@$(COMPOSE) ps
	@echo
	@docker exec $(CONTAINER) ipactl status 2>/dev/null || echo "(IPA not running or not installed)"

## Open a shell inside the running container
shell:
	docker exec -it $(CONTAINER) /bin/bash

## Pull latest image and recreate container (preserves data)
update:
	$(COMPOSE) pull
	$(COMPOSE) up -d --force-recreate
	@echo "Container updated. Run 'make logs' to monitor the upgrade."

## Wipe data volume and remove container (DESTRUCTIVE — full reinstall)
clean:
	@echo "WARNING: This will delete all IPA data and force a full reinstall."
	@read -rp "Type 'yes' to confirm: " c && [ "$$c" = "yes" ] || exit 1
	$(COMPOSE) down
	docker run --rm -v "$$(pwd)/data:/data:Z" alpine sh -c 'rm -rf /data/* /data/.[!.]*'
	@echo "Data wiped. Run 'make start' to reinstall."
