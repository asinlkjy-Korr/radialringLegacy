#import <UIKit/UIKit.h>
#import <QuartzCore/QuartzCore.h>
#import <objc/runtime.h>

@interface SBIconView : UIView
@end

@interface SBIconListView : UIView
- (NSArray *)icons;
- (SBIconView *)viewForIcon:(id)icon;
@end

static const void *kWheelAngleKey = &kWheelAngleKey;
static const void *kWheelVelocityKey = &kWheelVelocityKey;
static const void *kDisplayLinkKey = &kDisplayLinkKey;
static const void *kLastTimestampKey = &kLastTimestampKey;
static const void *kGestureAddedKey = &kGestureAddedKey;
static const void *kCachedIconViewsKey = &kCachedIconViewsKey;

static const void *kCenterCardKey = &kCenterCardKey;
static const void *kClockContainerKey = &kClockContainerKey;
static const void *kTimeLabelKey = &kTimeLabelKey;
static const void *kDateLabelKey = &kDateLabelKey;
static const void *kClockTimerKey = &kClockTimerKey;

static const void *kWatchContainerKey = &kWatchContainerKey;
static const void *kWatchLabelKey = &kWatchLabelKey;
static const void *kStartStopButtonKey = &kStartStopButtonKey;
static const void *kWatchTimerKey = &kWatchTimerKey;
static const void *kWatchRunningKey = &kWatchRunningKey;
static const void *kWatchElapsedKey = &kWatchElapsedKey;
static const void *kWatchStartTimeKey = &kWatchStartTimeKey;
static const void *kModeSegmentKey = &kModeSegmentKey;

static const void *kNeonOuterLayerKey = &kNeonOuterLayerKey;
static const void *kNeonMidLayerKey = &kNeonMidLayerKey;
static const void *kNeonCoreLayerKey = &kNeonCoreLayerKey;
static const void *kNeonDisplayLinkKey = &kNeonDisplayLinkKey;
static const void *kNeonHueKey = &kNeonHueKey;
static const void *kNeonPhaseKey = &kNeonPhaseKey;
static const void *kNeonPerimeterKey = &kNeonPerimeterKey;

static const void *kAutoSpinTimerKey = &kAutoSpinTimerKey;
static const void *kAutoSpinningKey = &kAutoSpinningKey;

@interface SBIconListView (RadialWheel) <UIGestureRecognizerDelegate>
- (BOOL)rr_isDock;
- (BOOL)rr_isCurrentVisiblePage;
- (CGFloat)rr_angle;
- (void)rr_setAngle:(CGFloat)angle;
- (CGFloat)rr_velocity;
- (void)rr_setVelocity:(CGFloat)velocity;
- (BOOL)rr_isAutoSpinning;
- (void)rr_setAutoSpinning:(BOOL)spinning;
- (void)rr_rebuildIconCache;
- (void)rr_layoutRadialIcons;
- (void)rr_setupWheelIfNeeded;
- (void)rr_setupCenterWidgetIfNeeded;
- (void)rr_setupNeonBorderOnView:(UIView *)card;
- (void)rr_startNeonAnimation;
- (void)rr_stepNeonAt60FPS:(CADisplayLink *)link;
- (void)rr_updateClockText;
- (void)rr_modeChanged:(UISegmentedControl *)seg;
- (void)rr_toggleWatch:(UIButton *)sender;
- (void)rr_resetWatch:(UIButton *)sender;
- (void)rr_updateWatchText;
- (void)rr_stopAllSpinning;
- (void)rr_scheduleAutoSpinAfterDelay;
- (void)rr_startAutoSpin;
- (void)rr_ensureDisplayLinkRunning;
- (void)rr_handlePan:(UIPanGestureRecognizer *)gesture;
- (void)rr_stepAnimation:(CADisplayLink *)link;
- (UIScrollView *)rr_parentScrollView;
@end

%hook SBIconListView

- (void)layoutIconsNow {
    %orig;
    if ([self rr_isDock]) return;
    [self rr_rebuildIconCache];
    [self rr_setupWheelIfNeeded];
    [self rr_setupCenterWidgetIfNeeded];
    [self rr_layoutRadialIcons];
}

- (void)layoutIconsIfNeeded:(double)arg1 animationType:(long long)arg2 options:(unsigned long long)arg3 {
    %orig;
    if ([self rr_isDock]) return;
    [self rr_rebuildIconCache];
    [self rr_setupWheelIfNeeded];
    [self rr_setupCenterWidgetIfNeeded];
    [self rr_layoutRadialIcons];
}

- (void)layoutIconsIfNeeded:(double)arg1 domino:(BOOL)arg2 {
    %orig;
    if ([self rr_isDock]) return;
    [self rr_rebuildIconCache];
    [self rr_setupWheelIfNeeded];
    [self rr_setupCenterWidgetIfNeeded];
    [self rr_layoutRadialIcons];
}

- (void)touchesBegan:(NSSet *)touches withEvent:(UIEvent *)event {
    if (![self rr_isDock]) {
        [self rr_stopAllSpinning];
    }
    %orig;
}

- (void)touchesEnded:(NSSet *)touches withEvent:(UIEvent *)event {
    %orig;
    if (![self rr_isDock] && [self rr_isCurrentVisiblePage]) {
        [self rr_scheduleAutoSpinAfterDelay];
    }
}

- (void)touchesCancelled:(NSSet *)touches withEvent:(UIEvent *)event {
    %orig;
    if (![self rr_isDock] && [self rr_isCurrentVisiblePage]) {
        [self rr_scheduleAutoSpinAfterDelay];
    }
}

- (void)dealloc {
    NSTimer *clockTimer = objc_getAssociatedObject(self, kClockTimerKey);
    if (clockTimer) [clockTimer invalidate];

    NSTimer *watchTimer = objc_getAssociatedObject(self, kWatchTimerKey);
    if (watchTimer) [watchTimer invalidate];

    NSTimer *idleTimer = objc_getAssociatedObject(self, kAutoSpinTimerKey);
    if (idleTimer) [idleTimer invalidate];

    CADisplayLink *link = objc_getAssociatedObject(self, kDisplayLinkKey);
    if (link) [link invalidate];

    CADisplayLink *neonLink = objc_getAssociatedObject(self, kNeonDisplayLinkKey);
    if (neonLink) [neonLink invalidate];

    %orig;
}

%new
- (BOOL)rr_isDock {
    Class dockClass = objc_getClass("SBDockIconListView");
    if (dockClass && [self isKindOfClass:dockClass]) {
        return YES;
    }
    if ([NSStringFromClass([self class]) rangeOfString:@"Dock"].location != NSNotFound) {
        return YES;
    }
    if (self.bounds.size.height > 0 && self.bounds.size.height < 130.0) {
        return YES;
    }
    return NO;
}

%new
- (BOOL)rr_isCurrentVisiblePage {
    if (self.hidden || self.alpha < 0.05 || !self.window) {
        return NO;
    }
    UIScrollView *scrollView = [self rr_parentScrollView];
    if (!scrollView) return YES;

    CGRect visibleRect = CGRectMake(scrollView.contentOffset.x,
                                    scrollView.contentOffset.y,
                                    scrollView.bounds.size.width,
                                    scrollView.bounds.size.height);
    CGRect selfFrameInScroll = [self convertRect:self.bounds toView:scrollView];
    CGRect intersection = CGRectIntersection(visibleRect, selfFrameInScroll);
    if (CGRectIsNull(intersection)) return NO;

    return (intersection.size.width >= selfFrameInScroll.size.width * 0.5);
}

%new
- (CGFloat)rr_angle {
    NSNumber *val = objc_getAssociatedObject(self, kWheelAngleKey);
    return val ? [val doubleValue] : 0.0;
}

%new
- (void)rr_setAngle:(CGFloat)angle {
    objc_setAssociatedObject(self, kWheelAngleKey, @(angle), OBJC_ASSOCIATION_RETAIN_NONATOMIC);
}

%new
- (CGFloat)rr_velocity {
    NSNumber *val = objc_getAssociatedObject(self, kWheelVelocityKey);
    return val ? [val doubleValue] : 0.0;
}

%new
- (void)rr_setVelocity:(CGFloat)velocity {
    objc_setAssociatedObject(self, kWheelVelocityKey, @(velocity), OBJC_ASSOCIATION_RETAIN_NONATOMIC);
}

%new
- (BOOL)rr_isAutoSpinning {
    NSNumber *val = objc_getAssociatedObject(self, kAutoSpinningKey);
    return [val boolValue];
}

%new
- (void)rr_setAutoSpinning:(BOOL)spinning {
    objc_setAssociatedObject(self, kAutoSpinningKey, @(spinning), OBJC_ASSOCIATION_RETAIN_NONATOMIC);
}

%new
- (UIScrollView *)rr_parentScrollView {
    UIView *parent = self.superview;
    while (parent) {
        if ([parent isKindOfClass:[UIScrollView class]]) {
            return (UIScrollView *)parent;
        }
        parent = parent.superview;
    }
    return nil;
}

%new
- (void)rr_rebuildIconCache {
    Class iconClass = objc_getClass("SBIconView");
    NSMutableArray *iconViews = [NSMutableArray array];
    for (UIView *subview in self.subviews) {
        if ((!iconClass || [subview isKindOfClass:iconClass]) && subview != objc_getAssociatedObject(self, kCenterCardKey) && !subview.hidden) {
            // Enable GPU layer rasterization so rotating icons doesn't re-render shadows/labels every frame
            subview.layer.shouldRasterize = YES;
            subview.layer.rasterizationScale = [UIScreen mainScreen].scale;
            [iconViews addObject:subview];
        }
    }
    objc_setAssociatedObject(self, kCachedIconViewsKey, iconViews, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
}

%new
- (void)rr_setupWheelIfNeeded {
    NSNumber *added = objc_getAssociatedObject(self, kGestureAddedKey);
    if ([added boolValue]) return;
    objc_setAssociatedObject(self, kGestureAddedKey, @YES, OBJC_ASSOCIATION_RETAIN_NONATOMIC);

    UIPanGestureRecognizer *pan = [[UIPanGestureRecognizer alloc] initWithTarget:self action:@selector(rr_handlePan:)];
    pan.cancelsTouchesInView = NO;
    pan.delegate = self;
    [self addGestureRecognizer:pan];

    if ([self rr_isCurrentVisiblePage]) {
        [self rr_scheduleAutoSpinAfterDelay];
    }
}

%new
- (BOOL)gestureRecognizerShouldBegin:(UIGestureRecognizer *)gestureRecognizer {
    if (![self rr_isCurrentVisiblePage]) return NO;

    if ([gestureRecognizer isKindOfClass:[UIPanGestureRecognizer class]]) {
        UIPanGestureRecognizer *pan = (UIPanGestureRecognizer *)gestureRecognizer;
        CGPoint loc = [pan locationInView:self];
        UIView *card = objc_getAssociatedObject(self, kCenterCardKey);
        if (card && CGRectContainsPoint(card.frame, loc)) {
            return NO;
        }

        CGPoint vel = [pan velocityInView:self];
        CGPoint center = CGPointMake(self.bounds.size.width * 0.5, self.bounds.size.height * 0.5);
        CGFloat dx = loc.x - center.x;
        CGFloat dy = loc.y - center.y;
        CGFloat dist = hypot(dx, dy);

        if (dist > 20.0) {
            CGFloat rx = dx / dist;
            CGFloat ry = dy / dist;
            CGFloat tx = -ry;
            CGFloat ty = rx;

            CGFloat tangentialSpeed = fabs(vel.x * tx + vel.y * ty);
            CGFloat radialSpeed = fabs(vel.x * rx + vel.y * ry);

            // Allow straight horizontal page swipes near middle Y band
            if (fabs(dy) < self.bounds.size.height * 0.24 && fabs(vel.x) > fabs(vel.y) * 1.6) {
                return NO;
            }
            return (tangentialSpeed >= radialSpeed * 0.75);
        }
    }
    return YES;
}

%new
- (BOOL)gestureRecognizer:(UIGestureRecognizer *)gestureRecognizer shouldRecognizeSimultaneouslyWithGestureRecognizer:(UIGestureRecognizer *)otherGestureRecognizer {
    return NO;
}

%new
- (void)rr_setupCenterWidgetIfNeeded {
    UIView *card = objc_getAssociatedObject(self, kCenterCardKey);
    if (!card) {
        CGFloat cardW = 166.0;
        CGFloat cardH = 114.0;
        card = [[UIView alloc] initWithFrame:CGRectMake(0, 0, cardW, cardH)];
        card.backgroundColor = [UIColor colorWithWhite:0.05 alpha:0.65];
        card.layer.cornerRadius = 18.0;
        card.clipsToBounds = NO;
        card.userInteractionEnabled = YES;

        [self rr_setupNeonBorderOnView:card];

        UISegmentedControl *seg = [[UISegmentedControl alloc] initWithItems:@[@"Clock", @"Watch"]];
        seg.frame = CGRectMake(12, 10, cardW - 24, 24);
        seg.selectedSegmentIndex = 0;
        seg.tintColor = [UIColor colorWithRed:0.15 green:0.85 blue:1.0 alpha:1.0];
        NSDictionary *attr = @{ NSFontAttributeName: [UIFont boldSystemFontOfSize:11.0],
                                NSForegroundColorAttributeName: [UIColor whiteColor] };
        [seg setTitleTextAttributes:attr forState:UIControlStateNormal];
        [seg setTitleTextAttributes:attr forState:UIControlStateSelected];
        [seg addTarget:self action:@selector(rr_modeChanged:) forControlEvents:UIControlEventValueChanged];
        [card addSubview:seg];
        objc_setAssociatedObject(self, kModeSegmentKey, seg, OBJC_ASSOCIATION_RETAIN_NONATOMIC);

        UIView *clockContainer = [[UIView alloc] initWithFrame:CGRectMake(0, 38, cardW, cardH - 42)];
        clockContainer.backgroundColor = [UIColor clearColor];

        UILabel *timeLabel = [[UILabel alloc] initWithFrame:CGRectMake(6, 4, cardW - 12, 38)];
        timeLabel.backgroundColor = [UIColor clearColor];
        timeLabel.textColor = [UIColor whiteColor];
        timeLabel.textAlignment = NSTextAlignmentCenter;
        timeLabel.font = [UIFont fontWithName:@"HelveticaNeue-Light" size:32.0] ?: [UIFont systemFontOfSize:32.0];

        UILabel *dateLabel = [[UILabel alloc] initWithFrame:CGRectMake(6, 44, cardW - 12, 20)];
        dateLabel.backgroundColor = [UIColor clearColor];
        dateLabel.textColor = [UIColor colorWithWhite:0.88 alpha:0.95];
        dateLabel.textAlignment = NSTextAlignmentCenter;
        dateLabel.font = [UIFont fontWithName:@"HelveticaNeue-Medium" size:12.5] ?: [UIFont boldSystemFontOfSize:12.5];

        [clockContainer addSubview:timeLabel];
        [clockContainer addSubview:dateLabel];
        [card addSubview:clockContainer];

        objc_setAssociatedObject(self, kClockContainerKey, clockContainer, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
        objc_setAssociatedObject(self, kTimeLabelKey, timeLabel, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
        objc_setAssociatedObject(self, kDateLabelKey, dateLabel, OBJC_ASSOCIATION_RETAIN_NONATOMIC);

        UIView *watchContainer = [[UIView alloc] initWithFrame:CGRectMake(0, 38, cardW, cardH - 42)];
        watchContainer.backgroundColor = [UIColor clearColor];
        watchContainer.hidden = YES;

        UILabel *watchLabel = [[UILabel alloc] initWithFrame:CGRectMake(6, 2, cardW - 12, 34)];
        watchLabel.backgroundColor = [UIColor clearColor];
        watchLabel.textColor = [UIColor whiteColor];
        watchLabel.textAlignment = NSTextAlignmentCenter;
        watchLabel.text = @"00:00.00";
        watchLabel.font = [UIFont fontWithName:@"CourierNewPS-BoldMT" size:24.0] ?: [UIFont boldSystemFontOfSize:24.0];
        [watchContainer addSubview:watchLabel];

        UIButton *startBtn = [UIButton buttonWithType:UIButtonTypeCustom];
        startBtn.frame = CGRectMake(12, 40, (cardW - 30) * 0.5, 26);
        startBtn.backgroundColor = [UIColor colorWithRed:0.18 green:0.72 blue:0.35 alpha:0.92];
        startBtn.layer.cornerRadius = 13.0;
        startBtn.titleLabel.font = [UIFont boldSystemFontOfSize:12.0];
        [startBtn setTitle:@"Start" forState:UIControlStateNormal];
        [startBtn setTitleColor:[UIColor whiteColor] forState:UIControlStateNormal];
        [startBtn addTarget:self action:@selector(rr_toggleWatch:) forControlEvents:UIControlEventTouchUpInside];
        [watchContainer addSubview:startBtn];

        UIButton *resetBtn = [UIButton buttonWithType:UIButtonTypeCustom];
        resetBtn.frame = CGRectMake(18 + (cardW - 30) * 0.5, 40, (cardW - 30) * 0.5, 26);
        resetBtn.backgroundColor = [UIColor colorWithWhite:0.32 alpha:0.92];
        resetBtn.layer.cornerRadius = 13.0;
        resetBtn.titleLabel.font = [UIFont boldSystemFontOfSize:12.0];
        [resetBtn setTitle:@"Reset" forState:UIControlStateNormal];
        [resetBtn setTitleColor:[UIColor whiteColor] forState:UIControlStateNormal];
        [resetBtn addTarget:self action:@selector(rr_resetWatch:) forControlEvents:UIControlEventTouchUpInside];
        [watchContainer addSubview:resetBtn];

        [card addSubview:watchContainer];

        objc_setAssociatedObject(self, kWatchContainerKey, watchContainer, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
        objc_setAssociatedObject(self, kWatchLabelKey, watchLabel, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
        objc_setAssociatedObject(self, kStartStopButtonKey, startBtn, OBJC_ASSOCIATION_RETAIN_NONATOMIC);

        [self addSubview:card];
        objc_setAssociatedObject(self, kCenterCardKey, card, OBJC_ASSOCIATION_RETAIN_NONATOMIC);

        [self rr_updateClockText];

        NSTimer *clockTimer = [NSTimer scheduledTimerWithTimeInterval:1.0
                                                               target:self
                                                             selector:@selector(rr_updateClockText)
                                                             userInfo:nil
                                                              repeats:YES];
        [[NSRunLoop mainRunLoop] addTimer:clockTimer forMode:NSRunLoopCommonModes];
        objc_setAssociatedObject(self, kClockTimerKey, clockTimer, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    }

    if (self.bounds.size.width > 0 && self.bounds.size.height > 0) {
        card.center = CGPointMake(self.bounds.size.width * 0.5, self.bounds.size.height * 0.5);
        [self sendSubviewToBack:card];
    }
}

%new
- (void)rr_setupNeonBorderOnView:(UIView *)card {
    CGRect borderRect = CGRectInset(card.bounds, -1.5, -1.5);
    CGFloat radius = 19.5;
    UIBezierPath *roundedPath = [UIBezierPath bezierPathWithRoundedRect:borderRect cornerRadius:radius];

    CGFloat w = borderRect.size.width;
    CGFloat h = borderRect.size.height;
    CGFloat straightW = MAX(0.0, w - 2.0 * radius);
    CGFloat straightH = MAX(0.0, h - 2.0 * radius);
    CGFloat perimeter = 2.0 * (straightW + straightH) + (2.0 * M_PI * radius);

    CGFloat dashLen = perimeter * 0.34;
    CGFloat gapLen = perimeter - dashLen;
    NSArray *dashPattern = @[@(dashLen), @(gapLen)];

    NSDictionary *noAnim = @{
        @"strokeColor": [NSNull null],
        @"shadowColor": [NSNull null],
        @"lineDashPhase": [NSNull null]
    };

    // Wide outer ambient neon bloom
    CAShapeLayer *outerGlow = [CAShapeLayer layer];
    outerGlow.frame = card.bounds;
    outerGlow.path = roundedPath.CGPath;
    outerGlow.fillColor = [UIColor clearColor].CGColor;
    outerGlow.strokeColor = [UIColor cyanColor].CGColor;
    outerGlow.lineWidth = 8.0;
    outerGlow.opacity = 0.45;
    outerGlow.lineCap = kCALineCapRound;
    outerGlow.lineDashPattern = dashPattern;
    outerGlow.actions = noAnim;
    [card.layer addSublayer:outerGlow];

    // Mid neon tube layer
    CAShapeLayer *midGlow = [CAShapeLayer layer];
    midGlow.frame = card.bounds;
    midGlow.path = roundedPath.CGPath;
    midGlow.fillColor = [UIColor clearColor].CGColor;
    midGlow.strokeColor = [UIColor cyanColor].CGColor;
    midGlow.lineWidth = 4.2;
    midGlow.lineCap = kCALineCapRound;
    midGlow.lineDashPattern = dashPattern;
    midGlow.shadowColor = [UIColor cyanColor].CGColor;
    midGlow.shadowOffset = CGSizeZero;
    midGlow.shadowRadius = 10.0;
    midGlow.shadowOpacity = 1.0;
    midGlow.actions = noAnim;
    [card.layer addSublayer:midGlow];

    // Inner bright hot-white neon filament core
    CAShapeLayer *coreLayer = [CAShapeLayer layer];
    coreLayer.frame = card.bounds;
    coreLayer.path = roundedPath.CGPath;
    coreLayer.fillColor = [UIColor clearColor].CGColor;
    coreLayer.strokeColor = [UIColor whiteColor].CGColor;
    coreLayer.lineWidth = 1.6;
    coreLayer.lineCap = kCALineCapRound;
    coreLayer.lineDashPattern = dashPattern;
    coreLayer.actions = noAnim;
    [card.layer addSublayer:coreLayer];

    objc_setAssociatedObject(self, kNeonOuterLayerKey, outerGlow, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    objc_setAssociatedObject(self, kNeonMidLayerKey, midGlow, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    objc_setAssociatedObject(self, kNeonCoreLayerKey, coreLayer, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    objc_setAssociatedObject(self, kNeonPerimeterKey, @(perimeter), OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    objc_setAssociatedObject(self, kNeonHueKey, @(0.5), OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    objc_setAssociatedObject(self, kNeonPhaseKey, @(0.0), OBJC_ASSOCIATION_RETAIN_NONATOMIC);

    [self rr_startNeonAnimation];
}

%new
- (void)rr_startNeonAnimation {
    CADisplayLink *existing = objc_getAssociatedObject(self, kNeonDisplayLinkKey);
    if (!existing) {
        CADisplayLink *neonLink = [CADisplayLink displayLinkWithTarget:self selector:@selector(rr_stepNeonAt60FPS:)];
        [neonLink addToRunLoop:[NSRunLoop mainRunLoop] forMode:NSRunLoopCommonModes];
        objc_setAssociatedObject(self, kNeonDisplayLinkKey, neonLink, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    }
}

%new
- (void)rr_stepNeonAt60FPS:(CADisplayLink *)link {
    if (![self rr_isCurrentVisiblePage]) return;

    CAShapeLayer *outerGlow = objc_getAssociatedObject(self, kNeonOuterLayerKey);
    CAShapeLayer *midGlow = objc_getAssociatedObject(self, kNeonMidLayerKey);
    CAShapeLayer *coreLayer = objc_getAssociatedObject(self, kNeonCoreLayerKey);
    if (!outerGlow || !midGlow || !coreLayer) return;

    CGFloat perimeter = [objc_getAssociatedObject(self, kNeonPerimeterKey) doubleValue];
    if (perimeter <= 0.0) return;

    CGFloat hue = [objc_getAssociatedObject(self, kNeonHueKey) doubleValue];
    CGFloat phase = [objc_getAssociatedObject(self, kNeonPhaseKey) doubleValue];
    CGFloat vel = [self rr_velocity];

    // Continuous forward RGB hue cycle (0.0 -> 1.0)
    CGFloat hueSpeed = 0.004 + (fabs(vel) * 0.0015);
    hue += hueSpeed;
    if (hue >= 1.0) hue -= 1.0;

    // Continuous forward dash phase around rounded-rect perimeter
    CGFloat dashSpeed = 2.2 + (fabs(vel) * 0.8);
    phase -= dashSpeed;
    if (phase < 0.0) phase += perimeter;

    objc_setAssociatedObject(self, kNeonHueKey, @(hue), OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    objc_setAssociatedObject(self, kNeonPhaseKey, @(phase), OBJC_ASSOCIATION_RETAIN_NONATOMIC);

    UIColor *rgbColor = [UIColor colorWithHue:hue saturation:1.0 brightness:1.0 alpha:1.0];
    CGColorRef cgColor = rgbColor.CGColor;

    outerGlow.strokeColor = cgColor;
    outerGlow.lineDashPhase = phase;

    midGlow.strokeColor = cgColor;
    midGlow.shadowColor = cgColor;
    midGlow.lineDashPhase = phase;

    coreLayer.lineDashPhase = phase;
}

%new
- (void)rr_modeChanged:(UISegmentedControl *)seg {
    UIView *card = objc_getAssociatedObject(self, kCenterCardKey);
    UIView *clockContainer = objc_getAssociatedObject(self, kClockContainerKey);
    UIView *watchContainer = objc_getAssociatedObject(self, kWatchContainerKey);
    if (!card || !clockContainer || !watchContainer) return;

    BOOL showWatch = (seg.selectedSegmentIndex == 1);
    UIViewAnimationOptions flipDir = showWatch ? UIViewAnimationOptionTransitionFlipFromRight : UIViewAnimationOptionTransitionFlipFromLeft;

    [UIView transitionWithView:card
                      duration:0.32
                       options:flipDir
                    animations:^{
                        clockContainer.hidden = showWatch;
                        watchContainer.hidden = !showWatch;
                    }
                    completion:nil];
}

%new
- (void)rr_toggleWatch:(UIButton *)sender {
    BOOL running = [objc_getAssociatedObject(self, kWatchRunningKey) boolValue];
    if (!running) {
        objc_setAssociatedObject(self, kWatchRunningKey, @YES, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
        objc_setAssociatedObject(self, kWatchStartTimeKey, @([NSDate timeIntervalSinceReferenceDate]), OBJC_ASSOCIATION_RETAIN_NONATOMIC);

        [sender setTitle:@"Pause" forState:UIControlStateNormal];
        sender.backgroundColor = [UIColor colorWithRed:0.90 green:0.55 blue:0.12 alpha:0.95];

        NSTimer *watchTimer = [NSTimer scheduledTimerWithTimeInterval:0.03
                                                               target:self
                                                             selector:@selector(rr_updateWatchText)
                                                             userInfo:nil
                                                              repeats:YES];
        [[NSRunLoop mainRunLoop] addTimer:watchTimer forMode:NSRunLoopCommonModes];
        objc_setAssociatedObject(self, kWatchTimerKey, watchTimer, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    } else {
        NSTimeInterval start = [objc_getAssociatedObject(self, kWatchStartTimeKey) doubleValue];
        NSTimeInterval prevElapsed = [objc_getAssociatedObject(self, kWatchElapsedKey) doubleValue];
        NSTimeInterval total = prevElapsed + ([NSDate timeIntervalSinceReferenceDate] - start);

        objc_setAssociatedObject(self, kWatchRunningKey, @NO, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
        objc_setAssociatedObject(self, kWatchElapsedKey, @(total), OBJC_ASSOCIATION_RETAIN_NONATOMIC);

        NSTimer *watchTimer = objc_getAssociatedObject(self, kWatchTimerKey);
        if (watchTimer) {
            [watchTimer invalidate];
            objc_setAssociatedObject(self, kWatchTimerKey, nil, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
        }

        [sender setTitle:@"Start" forState:UIControlStateNormal];
        sender.backgroundColor = [UIColor colorWithRed:0.18 green:0.72 blue:0.35 alpha:0.92];
        [self rr_updateWatchText];
    }
}

%new
- (void)rr_resetWatch:(UIButton *)sender {
    NSTimer *watchTimer = objc_getAssociatedObject(self, kWatchTimerKey);
    if (watchTimer) {
        [watchTimer invalidate];
        objc_setAssociatedObject(self, kWatchTimerKey, nil, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    }

    objc_setAssociatedObject(self, kWatchRunningKey, @NO, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    objc_setAssociatedObject(self, kWatchElapsedKey, @(0.0), OBJC_ASSOCIATION_RETAIN_NONATOMIC);

    UIButton *startBtn = objc_getAssociatedObject(self, kStartStopButtonKey);
    if (startBtn) {
        [startBtn setTitle:@"Start" forState:UIControlStateNormal];
        startBtn.backgroundColor = [UIColor colorWithRed:0.18 green:0.72 blue:0.35 alpha:0.92];
    }

    UILabel *watchLabel = objc_getAssociatedObject(self, kWatchLabelKey);
    if (watchLabel) {
        watchLabel.text = @"00:00.00";
    }
}

%new
- (void)rr_updateWatchText {
    UILabel *watchLabel = objc_getAssociatedObject(self, kWatchLabelKey);
    if (!watchLabel) return;

    NSTimeInterval total = [objc_getAssociatedObject(self, kWatchElapsedKey) doubleValue];
    BOOL running = [objc_getAssociatedObject(self, kWatchRunningKey) boolValue];
    if (running) {
        NSTimeInterval start = [objc_getAssociatedObject(self, kWatchStartTimeKey) doubleValue];
        total += ([NSDate timeIntervalSinceReferenceDate] - start);
    }

    int minutes = ((int)total) / 60;
    int seconds = ((int)total) % 60;
    int centiseconds = (int)((total - floor(total)) * 100.0);

    watchLabel.text = [NSString stringWithFormat:@"%02d:%02d.%02d", minutes, seconds, centiseconds];
}

%new
- (void)rr_updateClockText {
    UILabel *timeLabel = objc_getAssociatedObject(self, kTimeLabelKey);
    UILabel *dateLabel = objc_getAssociatedObject(self, kDateLabelKey);
    if (!timeLabel || !dateLabel) return;

    NSDate *now = [NSDate date];

    static NSDateFormatter *timeFormatter = nil;
    static NSDateFormatter *dateFormatter = nil;
    if (!timeFormatter) {
        timeFormatter = [[NSDateFormatter alloc] init];
        [timeFormatter setDateFormat:@"HH:mm"];
    }
    if (!dateFormatter) {
        dateFormatter = [[NSDateFormatter alloc] init];
        [dateFormatter setDateFormat:@"EEE, MMM d"];
    }

    timeLabel.text = [timeFormatter stringFromDate:now];
    dateLabel.text = [dateFormatter stringFromDate:now];
}

%new
- (void)rr_stopAllSpinning {
    NSTimer *idleTimer = objc_getAssociatedObject(self, kAutoSpinTimerKey);
    if (idleTimer) {
        [idleTimer invalidate];
        objc_setAssociatedObject(self, kAutoSpinTimerKey, nil, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    }

    [self rr_setAutoSpinning:NO];
    [self rr_setVelocity:0.0];

    CADisplayLink *existingLink = objc_getAssociatedObject(self, kDisplayLinkKey);
    if (existingLink) {
        [existingLink invalidate];
        objc_setAssociatedObject(self, kDisplayLinkKey, nil, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    }
    objc_setAssociatedObject(self, kLastTimestampKey, nil, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
}

%new
- (void)rr_scheduleAutoSpinAfterDelay {
    if (![self rr_isCurrentVisiblePage]) return;

    NSTimer *existing = objc_getAssociatedObject(self, kAutoSpinTimerKey);
    if (existing) {
        [existing invalidate];
    }

    NSTimer *idleTimer = [NSTimer scheduledTimerWithTimeInterval:2.0
                                                          target:self
                                                        selector:@selector(rr_startAutoSpin)
                                                        userInfo:nil
                                                         repeats:NO];
    [[NSRunLoop mainRunLoop] addTimer:idleTimer forMode:NSRunLoopCommonModes];
    objc_setAssociatedObject(self, kAutoSpinTimerKey, idleTimer, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
}

%new
- (void)rr_startAutoSpin {
    if (![self rr_isCurrentVisiblePage]) return;

    objc_setAssociatedObject(self, kAutoSpinTimerKey, nil, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    [self rr_setAutoSpinning:YES];
    [self rr_setVelocity:1.50];
    [self rr_ensureDisplayLinkRunning];
}

%new
- (void)rr_ensureDisplayLinkRunning {
    CADisplayLink *existingLink = objc_getAssociatedObject(self, kDisplayLinkKey);
    if (!existingLink) {
        objc_setAssociatedObject(self, kLastTimestampKey, @([NSDate timeIntervalSinceReferenceDate]), OBJC_ASSOCIATION_RETAIN_NONATOMIC);
        CADisplayLink *link = [CADisplayLink displayLinkWithTarget:self selector:@selector(rr_stepAnimation:)];
        [link addToRunLoop:[NSRunLoop mainRunLoop] forMode:NSRunLoopCommonModes];
        objc_setAssociatedObject(self, kDisplayLinkKey, link, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    }
}

%new
- (void)rr_layoutRadialIcons {
    if ([self rr_isDock]) return;

    NSArray *iconViews = objc_getAssociatedObject(self, kCachedIconViewsKey);
    if (!iconViews || iconViews.count == 0) {
        [self rr_rebuildIconCache];
        iconViews = objc_getAssociatedObject(self, kCachedIconViewsKey);
    }

    NSUInteger count = iconViews.count;
    if (count == 0) return;

    CGFloat width = self.bounds.size.width;
    CGFloat height = self.bounds.size.height;
    if (width <= 0 || height <= 0) return;

    CGFloat centerX = width * 0.5;
    CGFloat centerY = height * 0.5;
    CGFloat radius = MIN(width, height) * 0.42;
    CGFloat baseAngle = [self rr_angle];
    CGFloat step = (2.0 * M_PI) / (CGFloat)count;

    CGFloat circumference = 2.0 * M_PI * radius;
    CGFloat iconWidth = ((UIView *)iconViews[0]).bounds.size.width;
    CGFloat scale = 1.0;
    if (iconWidth > 0 && (iconWidth * count) > (circumference * 0.85)) {
        scale = (circumference * 0.85) / (iconWidth * count);
        scale = MAX(0.55, MIN(1.0, scale));
    }

    // Batch CALayer updates without implicit CoreAnimation transitions for silky 60fps rotation
    [CATransaction begin];
    [CATransaction setDisableActions:YES];

    for (NSUInteger i = 0; i < count; i++) {
        UIView *iconView = iconViews[i];
        CGFloat theta = baseAngle + (i * step) - M_PI_2;

        CGFloat x = centerX + radius * cos(theta);
        CGFloat y = centerY + radius * sin(theta);

        CGFloat rotation = theta + M_PI_2;
        CGAffineTransform transform = CGAffineTransformMakeRotation(rotation);
        if (scale < 0.999) {
            transform = CGAffineTransformScale(transform, scale, scale);
        }

        // Update CALayer position & affineTransform directly instead of UIView layout passes
        CALayer *iconLayer = iconView.layer;
        iconLayer.position = CGPointMake(x, y);
        iconLayer.affineTransform = transform;
    }

    [CATransaction commit];
}

%new
- (void)rr_handlePan:(UIPanGestureRecognizer *)gesture {
    if (![self rr_isCurrentVisiblePage]) return;

    CGPoint center = CGPointMake(self.bounds.size.width * 0.5, self.bounds.size.height * 0.5);
    CGPoint location = [gesture locationInView:self];
    CGPoint velocity = [gesture velocityInView:self];

    CGFloat dx = location.x - center.x;
    CGFloat dy = location.y - center.y;
    CGFloat distSq = dx * dx + dy * dy;

    UIScrollView *scrollView = [self rr_parentScrollView];

    if (gesture.state == UIGestureRecognizerStateBegan) {
        if (scrollView) scrollView.scrollEnabled = NO;
        [self rr_stopAllSpinning];
    } else if (gesture.state == UIGestureRecognizerStateChanged) {
        CGPoint translation = [gesture translationInView:self];
        [gesture setTranslation:CGPointZero inView:self];

        if (distSq > 64.0) {
            CGFloat dTheta = (dx * translation.y - dy * translation.x) / distSq;
            [self rr_setAngle:[self rr_angle] + dTheta];
            [self rr_layoutRadialIcons];
        }
    } else if (gesture.state == UIGestureRecognizerStateEnded || gesture.state == UIGestureRecognizerStateCancelled || gesture.state == UIGestureRecognizerStateFailed) {
        if (scrollView) scrollView.scrollEnabled = YES;

        if (distSq > 64.0) {
            CGFloat angularVel = (dx * velocity.y - dy * velocity.x) / distSq;
            angularVel = MAX(-15.0, MIN(15.0, angularVel));
            [self rr_setAutoSpinning:NO];
            [self rr_setVelocity:angularVel];
            [self rr_ensureDisplayLinkRunning];
        } else {
            [self rr_scheduleAutoSpinAfterDelay];
        }
    }
}

%new
- (void)rr_stepAnimation:(CADisplayLink *)link {
    if (![self rr_isCurrentVisiblePage]) {
        [self rr_stopAllSpinning];
        return;
    }

    NSTimeInterval now = [NSDate timeIntervalSinceReferenceDate];
    NSNumber *lastNum = objc_getAssociatedObject(self, kLastTimestampKey);
    NSTimeInterval dt = lastNum ? (now - [lastNum doubleValue]) : (1.0 / 60.0);
    if (dt <= 0.0 || dt > 0.1) dt = 1.0 / 60.0;
    objc_setAssociatedObject(self, kLastTimestampKey, @(now), OBJC_ASSOCIATION_RETAIN_NONATOMIC);

    if ([self rr_isAutoSpinning]) {
        CGFloat vel = [self rr_velocity];
        [self rr_setAngle:[self rr_angle] + vel * dt];
        [self rr_layoutRadialIcons];
        return;
    }

    CGFloat vel = [self rr_velocity];
    if (fabs(vel) < 0.05) {
        [link invalidate];
        objc_setAssociatedObject(self, kDisplayLinkKey, nil, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
        objc_setAssociatedObject(self, kLastTimestampKey, nil, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
        [self rr_setVelocity:0.0];
        [self rr_scheduleAutoSpinAfterDelay];
        return;
    }

    [self rr_setAngle:[self rr_angle] + vel * dt];
    [self rr_setVelocity:vel * 0.94];
    [self rr_layoutRadialIcons];
}

%end
