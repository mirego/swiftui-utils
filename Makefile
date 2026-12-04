PODSPEC := SwiftUI-Utils.podspec
CURRENT_VERSION := $(shell sed -nE 's/.*spec\.version[[:space:]]*=[[:space:]]*"([0-9]+\.[0-9]+\.[0-9]+)".*/\1/p' $(PODSPEC))

MAJOR := $(word 1,$(subst ., ,$(CURRENT_VERSION)))
MINOR := $(word 2,$(subst ., ,$(CURRENT_VERSION)))
PATCH := $(word 3,$(subst ., ,$(CURRENT_VERSION)))

BUMP_TYPE := $(word 2,$(MAKECMDGOALS))

.PHONY: bump major minor patch
bump: ## Bump the version, commit and tag: make bump major|minor|patch
	@test -n "$(CURRENT_VERSION)" || { echo "Could not read current version from $(PODSPEC)"; exit 1; }
	@set -e; \
	case "$(BUMP_TYPE)" in \
		major) new="$$(($(MAJOR) + 1)).0.0" ;; \
		minor) new="$(MAJOR).$$(($(MINOR) + 1)).0" ;; \
		patch) new="$(MAJOR).$(MINOR).$$(($(PATCH) + 1))" ;; \
		*) echo "Usage: make bump major|minor|patch"; exit 1 ;; \
	esac; \
	sed -i '' -E "s/(spec\.version[[:space:]]*=[[:space:]]*\")[0-9]+\.[0-9]+\.[0-9]+(\")/\1$$new\2/" $(PODSPEC); \
	git add $(PODSPEC); \
	git commit -m "bump pod version to $$new" -- $(PODSPEC); \
	git tag "$$new"; \
	echo "Bumped version: $(CURRENT_VERSION) -> $$new (committed and tagged $$new)"

ifeq ($(firstword $(MAKECMDGOALS)),bump)
major minor patch:
	@:
endif
