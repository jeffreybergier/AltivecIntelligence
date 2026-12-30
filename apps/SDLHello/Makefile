ALTIVEC_ROOT ?= /altivec
include $(ALTIVEC_ROOT)/make/entry.mk

PLATFORM ?= mac
PRODUCTS = SDLHello
SDLHello_TYPE = app
SDLHello_SOURCES = main.c
SDLHello_SDL2 = static
SDLHello_SDL2_GFX = static
SDLHello_PLIST = Info-$(PLATFORM).plist
ifeq ($(PLATFORM),phone)
SDLHello_SIGN = 1
# The iPhone 5 opts into its full screen height via a 568-point launch image.
SDLHello_RESOURCES = Default-568h@2x.png
include $(ALTIVEC_ROOT)/altivec_common_phone.mk
else ifeq ($(PLATFORM),mac)
include $(ALTIVEC_ROOT)/altivec_common_mac.mk
else
$(error Expected PLATFORM=mac or PLATFORM=phone)
endif
