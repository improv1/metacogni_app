# Make targets for resetting and seeding the Firestore database.
#
# Auth: uses the service-account JSON in the project root via
# GOOGLE_APPLICATION_CREDENTIALS. Edit SERVICE_ACCOUNT below if you rotate it.

SERVICE_ACCOUNT := learning-game-app-efc57-firebase-adminsdk-fbsvc-f329b1620b.json
PROJECT_ID      := learning-game-app-efc57

export GOOGLE_APPLICATION_CREDENTIALS := $(abspath $(SERVICE_ACCOUNT))

PROJECT_NAME    := $(notdir $(CURDIR))
ARCHIVE_OUT     := $(HOME)/Desktop/$(PROJECT_NAME).zip

.PHONY: help install reset seed seed-demo fresh check archive

help:
	@echo "Database tasks (project: $(PROJECT_ID))"
	@echo ""
	@echo "  make install     install scripts/ npm deps (run once)"
	@echo "  make reset       wipe all Firestore content (Auth accounts kept)"
	@echo "  make seed        create super_admin + initial subjects/questions"
	@echo "  make seed-demo   seed lessons + 2 games per subject (idempotent)"
	@echo "  make fresh       reset + seed + seed-demo (full clean rebuild)"
	@echo "  make check       verify service-account JSON is present"
	@echo "  make archive     zip source-only project to $(ARCHIVE_OUT)"

check:
	@test -f "$(SERVICE_ACCOUNT)" || { \
		echo "ERROR: missing $(SERVICE_ACCOUNT)"; \
		echo "Place the Firebase Admin service-account JSON at the project root."; \
		exit 1; \
	}
	@test -d scripts/node_modules || { \
		echo "ERROR: scripts/node_modules missing — run 'make install' first"; \
		exit 1; \
	}

install:
	cd scripts && npm install

reset: check
	cd scripts && node reset_db.js

seed: check
	cd scripts && node seed_admin.js

seed-demo: check
	cd scripts && node seed_demo.js

fresh: check reset seed seed-demo
	@echo ""
	@echo "Fresh database ready. Login: admin@metacogni.app / Admin123!"

archive:
	@rm -f "$(ARCHIVE_OUT)"
	@cd .. && zip -rq "$(ARCHIVE_OUT)" "$(PROJECT_NAME)" \
		-x "$(PROJECT_NAME)/build/*" \
		   "$(PROJECT_NAME)/.dart_tool/*" \
		   "$(PROJECT_NAME)/.idea/*" \
		   "$(PROJECT_NAME)/.vscode/*" \
		   "$(PROJECT_NAME)/ios/Pods/*" \
		   "$(PROJECT_NAME)/ios/.symlinks/*" \
		   "$(PROJECT_NAME)/ios/Flutter/Flutter.framework/*" \
		   "$(PROJECT_NAME)/ios/Flutter/Flutter.podspec" \
		   "$(PROJECT_NAME)/macos/Pods/*" \
		   "$(PROJECT_NAME)/macos/Flutter/ephemeral/*" \
		   "$(PROJECT_NAME)/android/.gradle/*" \
		   "$(PROJECT_NAME)/android/build/*" \
		   "$(PROJECT_NAME)/android/app/build/*" \
		   "$(PROJECT_NAME)/android/local.properties" \
		   "$(PROJECT_NAME)/linux/build/*" \
		   "$(PROJECT_NAME)/linux/flutter/ephemeral/*" \
		   "$(PROJECT_NAME)/windows/build/*" \
		   "$(PROJECT_NAME)/windows/flutter/ephemeral/*" \
		   "$(PROJECT_NAME)/scripts/node_modules/*" \
		   "$(PROJECT_NAME)/$(SERVICE_ACCOUNT)" \
		   "*/.DS_Store"
	@du -h "$(ARCHIVE_OUT)" | awk '{print "Wrote " $$2 " (" $$1 ")"}'
