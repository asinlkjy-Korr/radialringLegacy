export THEOS_DEVICE_IP = localhost
ARCHS = armv7 arm64
TARGET = iphone:clang:10.3:6.0

include $(THEOS)/makefiles/common.mk

TWEAK_NAME = RadialRingLegacy

RadialRingLegacy_FILES = Tweak.xm
RadialRingLegacy_CFLAGS = -fobjc-arc -fno-modules -fno-exceptions -Wno-deprecated-declarations -Wno-deprecated-module-dot-map
RadialRingLegacy_LDFLAGS = -Wl,-ld_classic -Wl,-undefined,dynamic_lookup -Wl,-w
RadialRingLegacy_FRAMEWORKS = UIKit QuartzCore CoreGraphics Foundation
RadialRingLegacy_LIBRARIES = objc

include $(THEOS_MAKE_PATH)/tweak.mk
