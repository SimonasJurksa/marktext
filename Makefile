.DEFAULT_GOAL := help

.PHONY: help mac-build mac-install

help: ## Show this list
	@grep -E '^[a-z-]+:.*## ' $(MAKEFILE_LIST) | awk -F ':.*## ' '{ printf "  make %-12s %s\n", $$1, $$2 }'

mac-build: ## macOS (Apple Silicon): build MarkText.app into dist/mac-arm64
	@bash scripts/build-macos.sh

mac-install: ## macOS (Apple Silicon): build, replace /Applications/MarkText.app and open it
	@bash scripts/build-macos.sh --install
