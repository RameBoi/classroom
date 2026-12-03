export ARCHS = armv7
export TARGET = iphone:clang:latest:8.0

include $(THEOS)/makefiles/common.mk

APPLICATION_NAME = Classroom
Classroom_FILES = main.m AppDelegate.m RootViewController.m
Classroom_FRAMEWORKS = UIKit Foundation CoreGraphics
Classroom_CFLAGS = -fobjc-arc -Wno-deprecated-declarations

include $(THEOS_MAKE_PATH)/application.mk
