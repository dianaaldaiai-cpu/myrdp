TARGET := iphone:clang:latest:15.0
ARCHS = arm64
INSTALL_TARGET_PROCESSES = Instagram YouTube
# Rootless: make package THEOS_PACKAGE_SCHEME=rootless

include $(THEOS)/makefiles/common.mk

TWEAK_NAME = InstaGlassBar
InstaGlassBar_FILES = Tweak.xm
InstaGlassBar_CFLAGS = -fobjc-arc -Wno-deprecated-declarations
InstaGlassBar_FRAMEWORKS = UIKit QuartzCore

include $(THEOS_MAKE_PATH)/tweak.mk

# يبني LiquidGlassKit قبل التحزيم (على ماك)
before-package::
	@test -d "layout/Library/Application Support/InstaGlassBar/LiquidGlassKit.framework" || bash scripts/build_lgk.sh
