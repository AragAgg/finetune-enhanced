SCHEME = FineTune
BUILD_DIR = .build
APP_NAME = FineTune.app
INSTALL_DIR = /Applications

.PHONY: build build-release install clean test uninstall

## Build debug configuration (ad-hoc signed, no Apple Developer ID required)
build:
	xcodebuild build \
		-scheme $(SCHEME) \
		-configuration Debug \
		-derivedDataPath $(BUILD_DIR) \
		CODE_SIGN_IDENTITY=- \
		CODE_SIGNING_REQUIRED=NO \
		CODE_SIGNING_ALLOWED=NO \
		ONLY_ACTIVE_ARCH=NO

## Build release configuration (ad-hoc signed)
build-release:
	xcodebuild build \
		-scheme $(SCHEME) \
		-configuration Release \
		-derivedDataPath $(BUILD_DIR) \
		CODE_SIGN_IDENTITY=- \
		CODE_SIGNING_REQUIRED=NO \
		CODE_SIGNING_ALLOWED=NO \
		ONLY_ACTIVE_ARCH=NO

## Build release and install to /Applications
install: build-release
	@echo "Installing $(APP_NAME) to $(INSTALL_DIR)..."
	@if [ -d "$(INSTALL_DIR)/$(APP_NAME)" ]; then \
		echo "Removing existing installation..."; \
		rm -rf "$(INSTALL_DIR)/$(APP_NAME)"; \
	fi
	cp -R "$(BUILD_DIR)/Build/Products/Release/$(APP_NAME)" "$(INSTALL_DIR)/"
	@echo ""
	@echo "FineTune Enhanced installed successfully!"
	@echo "Open from Applications or Spotlight."

## Remove from /Applications
uninstall:
	@if [ -d "$(INSTALL_DIR)/$(APP_NAME)" ]; then \
		rm -rf "$(INSTALL_DIR)/$(APP_NAME)"; \
		echo "FineTune removed from $(INSTALL_DIR)."; \
	else \
		echo "FineTune is not installed in $(INSTALL_DIR)."; \
	fi

## Run unit tests
test:
	xcodebuild test \
		-scheme $(SCHEME) \
		-configuration Debug \
		-derivedDataPath $(BUILD_DIR) \
		CODE_SIGN_IDENTITY=- \
		CODE_SIGNING_REQUIRED=NO \
		CODE_SIGNING_ALLOWED=NO \
		-skip-testing:FineTuneUITests

## Remove build artifacts
clean:
	rm -rf $(BUILD_DIR)
	xcodebuild clean -scheme $(SCHEME) 2>/dev/null || true
