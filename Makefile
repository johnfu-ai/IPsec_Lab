.PHONY: help doctor pki lab generate down book serve clean

help:
	@echo "IPsec 学习指南"
	@echo "  make doctor     - check docker / tshark prerequisites"
	@echo "  make pki        - sudo: regenerate ECDSA-256 PKI (pki/)"
	@echo "  make lab        - sudo: build + run the full Docker lab"
	@echo "  make generate   - rerun lab, write captures/learning/ artifacts"
	@echo "  make down       - stop and remove the lab containers"
	@echo "  make book       - build GitBook site into _book/ (Honkit)"
	@echo "  make serve      - preview GitBook at http://localhost:4000"
	@echo "  make clean      - remove node caches"

doctor:
	@command -v docker >/dev/null && docker --version || echo "docker: missing (needed for make lab / generate)"
	@docker compose version >/dev/null 2>&1 && echo "docker compose: ok" || echo "docker compose: missing"
	@command -v tshark >/dev/null && tshark -v | head -1 || echo "tshark: missing (needed for make generate)"

pki:
	sudo scripts/pki-setup.sh

lab:
	sudo scripts/docker-build.sh

generate:
	bash scripts/generate-learning-artifacts.sh

down:
	docker compose down

book:
	npx honkit build

serve:
	npx honkit serve

clean:
	rm -rf node_modules/.cache __pycache__
