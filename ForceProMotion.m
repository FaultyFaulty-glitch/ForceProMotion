#import <UIKit/UIKit.h>
#import <QuartzCore/QuartzCore.h>
#import <objc/runtime.h>

static const NSInteger targetFPS = 120;
static void (*originalFPS)(CADisplayLink *, SEL, NSInteger);
static void (*originalRange)(CADisplayLink *, SEL, CAFrameRateRange);
static void (*originalInterval)(CADisplayLink *, SEL, NSInteger);
static void (*originalAdd)(CADisplayLink *, SEL, NSRunLoop *, NSRunLoopMode);

// UIKit can implement one setter in terms of another. Let nested calls through.
static _Thread_local BOOL applyingRate;

static CAFrameRateRange targetRange(void) {
    return CAFrameRateRangeMake(targetFPS, targetFPS, targetFPS);
}

static void forceFPS(CADisplayLink *link, SEL cmd, NSInteger fps) {
    if (applyingRate) return originalFPS(link, cmd, fps);
    applyingRate = YES;
    originalFPS(link, cmd, targetFPS);
    applyingRate = NO;
}

static void forceRange(CADisplayLink *link, SEL cmd, CAFrameRateRange range) {
    if (applyingRate) return originalRange(link, cmd, range);
    applyingRate = YES;
    originalRange(link, cmd, targetRange());
    applyingRate = NO;
}

static void requestRate(CADisplayLink *link) {
    if (originalRange) {
        link.preferredFrameRateRange = targetRange();
    } else if (originalFPS) {
        link.preferredFramesPerSecond = targetFPS;
    }
}

static void forceInterval(CADisplayLink *link, SEL cmd, NSInteger interval) {
    if (applyingRate) return originalInterval(link, cmd, interval);
    // This legacy API takes a frame divisor. One requests every refresh.
    applyingRate = YES;
    originalInterval(link, cmd, 1);
    applyingRate = NO;
    requestRate(link);
}

static void addToLoop(CADisplayLink *link, SEL cmd, NSRunLoop *loop, NSRunLoopMode mode) {
    originalAdd(link, cmd, loop, mode);
    requestRate(link);
}

#define FPM_HOOK(method, saved, replacement) do { \
    Method m = (method); \
    if (m) { \
        saved = (__typeof__(saved))method_getImplementation(m); \
        method_setImplementation(m, (IMP)replacement); \
    } \
} while (0)

__attribute__((constructor))
static void initialize(void) {
    @autoreleasepool {
        Class cls = [CADisplayLink class];
        FPM_HOOK(class_getInstanceMethod(cls, @selector(setPreferredFrameRateRange:)),
                 originalRange, forceRange);
        FPM_HOOK(class_getInstanceMethod(cls, @selector(setPreferredFramesPerSecond:)),
                 originalFPS, forceFPS);
        FPM_HOOK(class_getInstanceMethod(cls, sel_registerName("setFrameInterval:")),
                 originalInterval, forceInterval);
        FPM_HOOK(class_getInstanceMethod(cls, @selector(addToRunLoop:forMode:)),
                 originalAdd, addToLoop);
    }
}
