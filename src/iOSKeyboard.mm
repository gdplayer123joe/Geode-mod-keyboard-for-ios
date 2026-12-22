#import <UIKit/UIKit.h>
#import <objc/runtime.h>
#include <Geode/Geode.hpp>

using namespace geode::prelude;

static enumKeyCodes mapHIDUsageToCocosKey(UIKeyboardHIDUsage usage) {
    switch (usage) {
        case UIKeyboardHIDUsageKeyboardSpacebar: return KEY_Space;
        case UIKeyboardHIDUsageKeyboardUpArrow: return KEY_Up;
        case UIKeyboardHIDUsageKeyboardDownArrow: return KEY_Down;
        case UIKeyboardHIDUsageKeyboardLeftArrow: return KEY_Left;
        case UIKeyboardHIDUsageKeyboardRightArrow: return KEY_Right;
        case UIKeyboardHIDUsageKeyboardW: return KEY_W;
        case UIKeyboardHIDUsageKeyboardA: return KEY_A;
        case UIKeyboardHIDUsageKeyboardS: return KEY_S;
        case UIKeyboardHIDUsageKeyboardD: return KEY_D;
        case UIKeyboardHIDUsageKeyboardReturnOrEnter: return KEY_Enter;
        case UIKeyboardHIDUsageKeyboardEscape: return KEY_Escape;
        case UIKeyboardHIDUsageKeyboardLeftShift:
        case UIKeyboardHIDUsageKeyboardRightShift: return KEY_Shift;
        case UIKeyboardHIDUsageKeyboardLeftControl:
        case UIKeyboardHIDUsageKeyboardRightControl: return KEY_Control;
        case UIKeyboardHIDUsageKeyboardLeftAlt:
        case UIKeyboardHIDUsageKeyboardRightAlt: return KEY_Alt;
        default: {
            if (usage >= UIKeyboardHIDUsageKeyboardA && usage <= UIKeyboardHIDUsageKeyboardZ) {
                return static_cast<enumKeyCodes>(KEY_A + (usage - UIKeyboardHIDUsageKeyboardA));
            }
            if (usage >= UIKeyboardHIDUsageKeyboard1 && usage <= UIKeyboardHIDUsageKeyboard9) {
                return static_cast<enumKeyCodes>(KEY_One + (usage - UIKeyboardHIDUsageKeyboard1));
            }
            if (usage == UIKeyboardHIDUsageKeyboard0) {
                return KEY_Zero;
            }
            return KEY_None;
        }
    }
}

static IMP orig_pressesBegan = nullptr;
static IMP orig_pressesEnded = nullptr;

static void swizzled_pressesBegan(id self, SEL _cmd, NSSet<UIPress*>* presses, UIPressesEvent* event) {
    bool handled = false;
    auto dispatcher = CCKeyboardDispatcher::get();
    if (dispatcher) {
        for (UIPress* press in presses) {
            if (press.key) {
                enumKeyCodes key = mapHIDUsageToCocosKey(press.key.keyCode);
                if (key != KEY_None) {
                    dispatcher->dispatchKeyboardMSG(key, true, false);
                    handled = true;
                }
            }
        }
    }
    if (!handled && orig_pressesBegan) {
        ((void(*)(id, SEL, NSSet<UIPress*>*, UIPressesEvent*))orig_pressesBegan)(self, _cmd, presses, event);
    }
}

static void swizzled_pressesEnded(id self, SEL _cmd, NSSet<UIPress*>* presses, UIPressesEvent* event) {
    bool handled = false;
    auto dispatcher = CCKeyboardDispatcher::get();
    if (dispatcher) {
        for (UIPress* press in presses) {
            if (press.key) {
                enumKeyCodes key = mapHIDUsageToCocosKey(press.key.keyCode);
                if (key != KEY_None) {
                    dispatcher->dispatchKeyboardMSG(key, false, false);
                    handled = true;
                }
            }
        }
    }
    if (!handled && orig_pressesEnded) {
        ((void(*)(id, SEL, NSSet<UIPress*>*, UIPressesEvent*))orig_pressesEnded)(self, _cmd, presses, event);
    }
}

$execute {
    Class responderClass = [UIResponder class];
    Method beganMethod = class_getInstanceMethod(responderClass, @selector(pressesBegan:withEvent:));
    if (beganMethod) {
        orig_pressesBegan = method_setImplementation(beganMethod, (IMP)swizzled_pressesBegan);
    }
    Method endedMethod = class_getInstanceMethod(responderClass, @selector(pressesEnded:withEvent:));
    if (endedMethod) {
        orig_pressesEnded = method_setImplementation(endedMethod, (IMP)swizzled_pressesEnded);
    }
}
