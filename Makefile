# Plain clang build for the iOS HUD app (no Theos required).
# Runs on macOS with Xcode command line tools.

APP      := Calculator.app
BIN      := $(APP)/Calculator
SDK      := $(shell xcrun --sdk iphoneos --show-sdk-path)
CXX      := $(shell xcrun --sdk iphoneos -f clang++)

SRCS     := $(shell find sources drawing_view unity_api helpers -name '*.mm' -o -name '*.m')

CFLAGS   := -arch arm64 -isysroot $(SDK) -miphoneos-version-min=14.0 \
            -fobjc-arc -O2 -Wno-everything \
            -Iheaders -Ihelpers -Iunity_api -Idrawing_view -Isources -Isources/KIF \
            -DNOTIFY_DESTROY_HUD=\"dev.metaware.external.destroyHUD\"
LDFLAGS  := -framework UIKit -framework Foundation -framework QuartzCore \
            -framework AVFoundation -framework CoreFoundation -framework IOKit \
            -framework CoreGraphics -framework CoreMedia -Wl,-undefined,dynamic_lookup

all: tipa

$(BIN): $(SRCS)
	@mkdir -p $(APP)
	$(CXX) $(CFLAGS) $(SRCS) $(LDFLAGS) -o $(BIN)

app: $(BIN)
	cp -R layout/Resources/. $(APP)/
	codesign --force --sign - --entitlements layout/entitlements.plist $(APP)

tipa: app
	rm -rf Payload PastaWare.tipa
	mkdir Payload
	cp -R $(APP) Payload/
	zip -qr PastaWare.tipa Payload

clean:
	rm -rf $(APP) Payload PastaWare.tipa

.PHONY: all app tipa clean
