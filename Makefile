include $(THEOS)/makefiles/common.mk

TOOL_NAME = dycow
dycow_FILES = main.m
dycow_CFLAGS = -fobjc-arc
dycow_FRAMEWORKS = Foundation

include $(THEOS_MAKE_PATH)/tool.mk
