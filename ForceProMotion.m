#import <UIKit/UIKit.h>
#import <QuartzCore/QuartzCore.h>
#import <objc/message.h>
#import <objc/runtime.h>

static const NSInteger targetFPS = 120;
static void (*originalFPS)(CADisplayLink *, SEL, NSInteger);
static void (*originalRange)(CADisplayLink *, SEL, CAFrameRateRange);
static void (*originalInterval)(CADisplayLink *, SEL, NSInteger);
static void (*originalAdd)(CADisplayLink *, SEL, NSRunLoop *, NSRunLoopMode);
static CADisplayLink *(*originalCreate)(id, SEL, id, SEL);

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

typedef struct {
    double start;
    double last;
    unsigned intervals;
} CallbackSample;

// Measure delivered callbacks. Ignore long gaps when a link is paused.
static double sampleRate(CallbackSample *sample, double now) {
    if (sample->last == 0 || now - sample->last > 0.5 || now <= sample->last) {
        *sample = (CallbackSample){now, now, 0};
        return 0;
    }
    sample->last = now;
    sample->intervals++;
    double elapsed = now - sample->start;
    if (elapsed < 5.0) return 0;
    double hz = sample->intervals / elapsed;
    *sample = (CallbackSample){now, now, 0};
    return hz;
}

// The link retains this observer, which retains the original target until
// invalidation. No additional display link or timer is scheduled.
@interface FPMCallbackObserver : NSObject {
    CallbackSample _sample;
}
@property(nonatomic, strong) id target;
@property(nonatomic) SEL action;
@property(nonatomic) BOOL takesLink;
- (void)tick:(CADisplayLink *)link;
@end

@implementation FPMCallbackObserver
- (void)tick:(CADisplayLink *)link {
    double hz;
    @synchronized (self) {
        hz = sampleRate(&_sample, CACurrentMediaTime());
    }
    id target = self.target;
    SEL action = self.action;
    if (hz > 0) {
        NSLog(@"[ForceProMotion] %s %s | %.1f callbacks/s (requested %ld Hz)",
              object_getClassName(target), sel_getName(action), hz, (long)targetFPS);
    }
    if (self.takesLink) {
        ((void (*)(id, SEL, CADisplayLink *))objc_msgSend)(target, action, link);
    } else {
        ((void (*)(id, SEL))objc_msgSend)(target, action);
    }
}
@end

static CADisplayLink *createLink(id cls, SEL cmd, id target, SEL action) {
    // Support both drawFrame and drawFrame:. Leave forwarded or unusual
    // signatures alone so their original dispatch stays intact.
    Method method = target && action ? class_getInstanceMethod(object_getClass(target), action) : NULL;
    if (!method) return originalCreate(cls, cmd, target, action);
    unsigned args = method_getNumberOfArguments(method);
    char type[16] = {0};
    method_getReturnType(method, type, sizeof(type));
    if (type[0] != 'v' || (args != 2 && args != 3))
        return originalCreate(cls, cmd, target, action);
    if (args == 3) {
        method_getArgumentType(method, 2, type, sizeof(type));
        if (type[0] != '@') return originalCreate(cls, cmd, target, action);
    }

    FPMCallbackObserver *observer = [FPMCallbackObserver new];
    observer.target = target;
    observer.action = action;
    observer.takesLink = args == 3;
    return originalCreate(cls, cmd, observer, @selector(tick:));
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
        FPM_HOOK(class_getClassMethod(cls, @selector(displayLinkWithTarget:selector:)),
                 originalCreate, createLink);
        NSLog(@"[ForceProMotion] Hooks installed (range=%d fps=%d interval=%d runLoop=%d observer=%d)",
              !!originalRange, !!originalFPS, !!originalInterval, !!originalAdd, !!originalCreate);
    }
}
