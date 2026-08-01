include $(THEOS)/makefiles/common.mk

export ARCHS = arm64
export TARGET = iphone:clang:latest:15.0

TOOL_NAME = dycow
dycow_FILES = main.m
dycow_CFLAGS = -fobjc-arc
dycow_FRAMEWORKS = Foundation

include $(THEOS_MAKE_PATH)/tool.mk
