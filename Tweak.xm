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
static const void *kGestureAddedKey = &kGestureAddedKey;
static const void *kClockViewKey = &kClockViewKey;
static const void *kTimeLabelKey = &kTimeLabelKey;
static const void *kDateLabelKey = &kDateLabelKey;
static const void *kClockTimerKey = &kClockTimerKey;
static const void *kAutoSpinTimerKey = &kAutoSpinTimerKey;
static const void *kAutoSpinningKey = &kAutoSpinningKey;
static const void *kModeControlKey = &kModeControlKey;
static const void *kClockContainerKey = &kClockContainerKey;
static const void *kWatchContainerKey = &kWatchContainerKey;
static const void *kWatchLabelKey = &kWatchLabelKey;
static const void *kWatchStartBtnKey = &kWatchStartBtnKey;
static const void *kWatchRunningKey = &kWatchRunningKey;
static const void *kWatchStartTimeKey = &kWatchStartTimeKey;
static const void *kWatchAccumulatedKey = &kWatchAccumulatedKey;
static const void *kWatchTimerKey = &kWatchTimerKey;
static const void *kNeonOuterLayerKey = &kNeonOuterLayerKey;
static const void *kNeonMidLayerKey = &kNeonMidLayerKey;
static const void *kNeonCoreLayerKey = &kNeonCoreLayerKey;
static const void *kNeonHueKey = &kNeonHueKey;
static const void *kNeonPhaseKey = &kNeonPhaseKey;
static const void *kNeonPerimeterKey = &kNeonPerimeterKey;
static const void *kNeonDisplayLinkKey = &kNeonDisplayLinkKey;
static const void *kCachedIconsKey = &kCachedIconsKey;
static const void *kLastFrameTimeKey = &kLastFrameTimeKey;

@interface SBIconListView (RadialWheel) <UIGestureRecognizerDelegate>
- (BOOL)rr_isDock;
- (BOOL)rr_isCurrentVisiblePage;
- (CGFloat)rr_angle;
- (void)rr_setAngle:(CGFloat)angle;
- (CGFloat)rr_velocity;
- (void)rr_setVelocity:(CGFloat)velocity;
- (BOOL)rr_isAutoSpinning;
- (void)rr_setAutoSpinning:(BOOL)spinning;
- (void)rr_refreshIconCache;
- (void)rr_layoutRadialIcons;
- (void)rr_setupWheelIfNeeded;
- (void)rr_setupCenterWidgetIfNeeded;
- (void)rr_setupNeonBorderForView:(UIView *)container;
- (void)rr_stepNeonAt60FPS:(CADisplayLink *)link;
- (void)rr_modeChanged:(UISegmentedControl *)sender;
- (void)rr_watchStartTapped:(UIButton *)sender;
- (void)rr_watchResetTapped:(UIButton *)sender;
- (void)rr_updateWatchText;
- (void)rr_updateClockText;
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
    [self rr_refreshIconCache];
    [self rr_setupWheelIfNeeded];
    [self rr_setupCenterWidgetIfNeeded];
    [self rr_layoutRadialIcons];
}

- (void)layoutIconsIfNeeded:(double)arg1 animationType:(long long)arg2 options:(unsigned long long)arg3 {
    %orig;
    if ([self rr_isDock]) return;
    [self rr_refreshIconCache];
    [self rr_setupWheelIfNeeded];
    [self rr_setupCenterWidgetIfNeeded];
    [self rr_layoutRadialIcons];
}

// iOS 6 - 8 fallback layout hook
- (void)layoutIconsIfNeeded:(double)arg1 domino:(BOOL)arg2 {
    %orig;
    if ([self rr_isDock]) return;
    [self rr_refreshIconCache];
    [self rr_setupWheelIfNeeded];
    [self rr_setupCenterWidgetIfNeeded];
    [self rr_layoutRadialIcons];
}

// iOS 13 - 14 SpringBoard layout hook
- (void)layoutIconsIfNeeded {
    %orig;
    if ([self rr_isDock]) return;
    [self rr_refreshIconCache];
    [self rr_setupWheelIfNeeded];
    [self rr_setupCenterWidgetIfNeeded];
    [self rr_layoutRadialIcons];
}

- (void)didAddSubview:(UIView *)subview {
    %orig;
    if (![self rr_isDock] && [subview isKindOfClass:objc_getClass("SBIconView")]) {
        [self rr_refreshIconCache];
    }
}

- (void)willRemoveSubview:(UIView *)subview {
    %orig;
    if (![self rr_isDock] && [subview isKindOfClass:objc_getClass("SBIconView")]) {
        objc_setAssociatedObject(self, kCachedIconsKey, nil, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    }
}

- (void)didMoveToWindow {
    %orig;
    if ([self rr_isDock]) return;
    if (self.window) {
        [self rr_scheduleAutoSpinAfterDelay];
    } else {
        [self rr_stopAllSpinning];
    }
}

- (void)touchesBegan:(NSSet *)touches withEvent:(UIEvent *)event {
    if (![self rr_isDock]) {
        [self rr_stopAllSpinning];
    }
    %orig;
}

- (void)touchesEnded:(NSSet *)touches withEvent:(UIEvent *)event {
    %orig;
    if (![self rr_isDock]) {
        [self rr_scheduleAutoSpinAfterDelay];
    }
}

- (void)touchesCancelled:(NSSet *)touches withEvent:(UIEvent *)event {
    %orig;
    if (![self rr_isDock]) {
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
    Class floatingDockClass = objc_getClass("SBFloatingDockIconListView");
    if (floatingDockClass && [self isKindOfClass:floatingDockClass]) {
        return YES;
    }
    NSString *className = NSStringFromClass([self class]);
    if ([className rangeOfString:@"Dock"].location != NSNotFound) {
        return YES;
    }
    // iOS 13-14 iconLocation property check
    if ([self respondsToSelector:@selector(iconLocation)]) {
        id loc = [self performSelector:@selector(iconLocation)];
        if ([loc isKindOfClass:[NSString class]] && [loc rangeOfString:@"Dock"].location != NSNotFound) {
            return YES;
        }
    }
    if (self.bounds.size.height > 0 && self.bounds.size.height < 140.0) {
        return YES;
    }
    return NO;
}

%new
- (BOOL)rr_isCurrentVisiblePage {
    if (!self.window || self.hidden || self.alpha <= 0.01) return NO;
    UIScrollView *scrollView = [self rr_parentScrollView];
    if (!scrollView) return YES;

    CGRect frameInScroll = [self convertRect:self.bounds toView:scrollView];
    CGRect visibleRect = CGRectMake(scrollView.contentOffset.x,
                                    scrollView.contentOffset.y,
                                    scrollView.bounds.size.width,
                                    scrollView.bounds.size.height);
    CGRect intersection = CGRectIntersection(frameInScroll, visibleRect);
    if (CGRectIsNull(intersection)) return NO;
    return intersection.size.width > (self.bounds.size.width * 0.5);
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
- (void)rr_refreshIconCache {
    NSMutableArray *iconViews = [NSMutableArray array];
    Class iconClass = objc_getClass("SBIconView");
    for (UIView *subview in self.subviews) {
        if (iconClass && [subview isKindOfClass:iconClass] && !subview.hidden) {
            subview.layer.shouldRasterize = YES;
            subview.layer.rasterizationScale = [UIScreen mainScreen].scale;
            [iconViews addObject:subview];
        }
    }
    objc_setAssociatedObject(self, kCachedIconsKey, iconViews, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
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

    [self rr_scheduleAutoSpinAfterDelay];
}

%new
- (BOOL)gestureRecognizerShouldBegin:(UIGestureRecognizer *)gestureRecognizer {
    if (![gestureRecognizer isKindOfClass:[UIPanGestureRecognizer class]]) return YES;
    if (![self rr_isCurrentVisiblePage]) return NO;

    UIPanGestureRecognizer *pan = (UIPanGestureRecognizer *)gestureRecognizer;
    CGPoint location = [pan locationInView:self];
    CGPoint velocity = [pan velocityInView:self];

    UIView *card = objc_getAssociatedObject(self, kClockViewKey);
    if (card && CGRectContainsPoint(card.frame, location)) {
        return NO;
    }

    CGPoint center = CGPointMake(self.bounds.size.width * 0.5, self.bounds.size.height * 0.5);
    CGFloat dx = location.x - center.x;
    CGFloat dy = location.y - center.y;
    CGFloat r = hypot(dx, dy);

    if (r < 45.0) return NO;

    CGFloat speed = hypot(velocity.x, velocity.y);
    if (speed < 1.0) return NO;

    CGFloat tangentCross = fabs(dx * velocity.y - dy * velocity.x) / (r * speed);
    return tangentCross > 0.55;
}

%new
- (BOOL)gestureRecognizer:(UIGestureRecognizer *)gestureRecognizer shouldRecognizeSimultaneouslyWithGestureRecognizer:(UIGestureRecognizer *)otherGestureRecognizer {
    return NO;
}

%new
- (void)rr_setupCenterWidgetIfNeeded {
    UIView *card = objc_getAssociatedObject(self, kClockViewKey);
    if (!card) {
        CGFloat cardW = 166.0;
        CGFloat cardH = 122.0;
        card = [[UIView alloc] initWithFrame:CGRectMake(0, 0, cardW, cardH)];
        card.backgroundColor = [UIColor colorWithWhite:0.06 alpha:0.68];
        card.layer.cornerRadius = 18.0;
        card.userInteractionEnabled = YES;

        [self rr_setupNeonBorderForView:card];

        UISegmentedControl *modeControl = [[UISegmentedControl alloc] initWithItems:@[@"Clock", @"Watch"]];
        modeControl.frame = CGRectMake(14, 10, cardW - 28, 24);
        modeControl.selectedSegmentIndex = 0;
        modeControl.tintColor = [UIColor colorWithRed:0.15 green:0.85 blue:1.0 alpha:1.0];
        if ([modeControl respondsToSelector:@selector(setSelectedSegmentTintColor:)]) {
            [modeControl performSelector:@selector(setSelectedSegmentTintColor:)
                              withObject:[UIColor colorWithRed:0.15 green:0.85 blue:1.0 alpha:0.85]];
        }
        NSDictionary *normalAttrs = @{
            NSForegroundColorAttributeName: [UIColor whiteColor],
            NSFontAttributeName: [UIFont boldSystemFontOfSize:11.0]
        };
        NSDictionary *selectedAttrs = @{
            NSForegroundColorAttributeName: [UIColor blackColor],
            NSFontAttributeName: [UIFont boldSystemFontOfSize:11.0]
        };
        [modeControl setTitleTextAttributes:normalAttrs forState:UIControlStateNormal];
        [modeControl setTitleTextAttributes:selectedAttrs forState:UIControlStateSelected];
        [modeControl addTarget:self action:@selector(rr_modeChanged:) forControlEvents:UIControlEventValueChanged];
        [card addSubview:modeControl];

        UIView *clockContainer = [[UIView alloc] initWithFrame:CGRectMake(0, 38, cardW, cardH - 42)];
        clockContainer.backgroundColor = [UIColor clearColor];

        UILabel *timeLabel = [[UILabel alloc] initWithFrame:CGRectMake(6, 4, cardW - 12, 42)];
        timeLabel.backgroundColor = [UIColor clearColor];
        timeLabel.textColor = [UIColor whiteColor];
        timeLabel.textAlignment = NSTextAlignmentCenter;
        timeLabel.font = [UIFont fontWithName:@"HelveticaNeue-Light" size:34.0] ?: [UIFont systemFontOfSize:34.0];
        timeLabel.shadowColor = [UIColor colorWithWhite:0.0 alpha:0.65];
        timeLabel.shadowOffset = CGSizeMake(0, 1);

        UILabel *dateLabel = [[UILabel alloc] initWithFrame:CGRectMake(6, 48, cardW - 12, 20)];
        dateLabel.backgroundColor = [UIColor clearColor];
        dateLabel.textColor = [UIColor colorWithWhite:0.90 alpha:0.95];
        dateLabel.textAlignment = NSTextAlignmentCenter;
        dateLabel.font = [UIFont fontWithName:@"HelveticaNeue-Medium" size:12.0] ?: [UIFont boldSystemFontOfSize:12.0];
        dateLabel.shadowColor = [UIColor colorWithWhite:0.0 alpha:0.65];
        dateLabel.shadowOffset = CGSizeMake(0, 1);

        [clockContainer addSubview:timeLabel];
        [clockContainer addSubview:dateLabel];
        [card addSubview:clockContainer];

        UIView *watchContainer = [[UIView alloc] initWithFrame:CGRectMake(0, 38, cardW, cardH - 42)];
        watchContainer.backgroundColor = [UIColor clearColor];
        watchContainer.hidden = YES;

        UILabel *watchLabel = [[UILabel alloc] initWithFrame:CGRectMake(6, 2, cardW - 12, 34)];
        watchLabel.backgroundColor = [UIColor clearColor];
        watchLabel.textColor = [UIColor whiteColor];
        watchLabel.textAlignment = NSTextAlignmentCenter;
        watchLabel.text = @"00:00.00";
        watchLabel.font = [UIFont fontWithName:@"HelveticaNeue-Light" size:26.0] ?: [UIFont systemFontOfSize:26.0];

        CGFloat btnW = (cardW - 32) * 0.5;
        UIButton *startBtn = [UIButton buttonWithType:UIButtonTypeCustom];
        startBtn.frame = CGRectMake(12, 42, btnW, 28);
        startBtn.backgroundColor = [UIColor colorWithRed:0.18 green:0.75 blue:0.35 alpha:0.92];
        startBtn.layer.cornerRadius = 8.0;
        startBtn.titleLabel.font = [UIFont boldSystemFontOfSize:12.0];
        [startBtn setTitle:@"Start" forState:UIControlStateNormal];
        [startBtn setTitleColor:[UIColor whiteColor] forState:UIControlStateNormal];
        [startBtn addTarget:self action:@selector(rr_watchStartTapped:) forControlEvents:UIControlEventTouchUpInside];

        UIButton *resetBtn = [UIButton buttonWithType:UIButtonTypeCustom];
        resetBtn.frame = CGRectMake(20 + btnW, 42, btnW, 28);
        resetBtn.backgroundColor = [UIColor colorWithWhite:0.38 alpha:0.90];
        resetBtn.layer.cornerRadius = 8.0;
        resetBtn.titleLabel.font = [UIFont boldSystemFontOfSize:12.0];
        [resetBtn setTitle:@"Reset" forState:UIControlStateNormal];
        [resetBtn setTitleColor:[UIColor whiteColor] forState:UIControlStateNormal];
        [resetBtn addTarget:self action:@selector(rr_watchResetTapped:) forControlEvents:UIControlEventTouchUpInside];

        [watchContainer addSubview:watchLabel];
        [watchContainer addSubview:startBtn];
        [watchContainer addSubview:resetBtn];
        [card addSubview:watchContainer];

        [self addSubview:card];

        objc_setAssociatedObject(self, kClockViewKey, card, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
        objc_setAssociatedObject(self, kModeControlKey, modeControl, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
        objc_setAssociatedObject(self, kClockContainerKey, clockContainer, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
        objc_setAssociatedObject(self, kWatchContainerKey, watchContainer, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
        objc_setAssociatedObject(self, kTimeLabelKey, timeLabel, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
        objc_setAssociatedObject(self, kDateLabelKey, dateLabel, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
        objc_setAssociatedObject(self, kWatchLabelKey, watchLabel, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
        objc_setAssociatedObject(self, kWatchStartBtnKey, startBtn, OBJC_ASSOCIATION_RETAIN_NONATOMIC);

        [self rr_updateClockText];

        NSTimer *timer = [NSTimer scheduledTimerWithTimeInterval:1.0
                                                          target:self
                                                        selector:@selector(rr_updateClockText)
                                                        userInfo:nil
                                                         repeats:YES];
        [[NSRunLoop mainRunLoop] addTimer:timer forMode:NSRunLoopCommonModes];
        objc_setAssociatedObject(self, kClockTimerKey, timer, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    }

    if (self.bounds.size.width > 0 && self.bounds.size.height > 0) {
        card.center = CGPointMake(self.bounds.size.width * 0.5, self.bounds.size.height * 0.5);
        [self sendSubviewToBack:card];
    }
}

%new
- (void)rr_setupNeonBorderForView:(UIView *)container {
    CGRect strokeRect = CGRectInset(container.bounds, 1.5, 1.5);
    CGFloat r = 16.5;
    UIBezierPath *borderPath = [UIBezierPath bezierPathWithRoundedRect:strokeRect cornerRadius:r];

    CGFloat w = strokeRect.size.width;
    CGFloat h = strokeRect.size.height;
    CGFloat perimeter = 2.0 * (w + h - 4.0 * r) + (2.0 * M_PI * r);

    CGFloat dashLen = perimeter * 0.42;
    CGFloat gapLen = perimeter - dashLen;

    NSDictionary *noActions = @{
        @"strokeColor": [NSNull null],
        @"shadowColor": [NSNull null],
        @"lineDashPhase": [NSNull null]
    };

    CAShapeLayer *outerGlow = [CAShapeLayer layer];
    outerGlow.frame = container.bounds;
    outerGlow.path = borderPath.CGPath;
    outerGlow.fillColor = [UIColor clearColor].CGColor;
    outerGlow.lineWidth = 7.0;
    outerGlow.lineCap = kCALineCapRound;
    outerGlow.lineDashPattern = @[@(dashLen), @(gapLen)];
    outerGlow.opacity = 0.55;
    outerGlow.shadowRadius = 14.0;
    outerGlow.shadowOpacity = 1.0;
    outerGlow.shadowOffset = CGSizeZero;
    outerGlow.actions = noActions;

    CAShapeLayer *midGlow = [CAShapeLayer layer];
    midGlow.frame = container.bounds;
    midGlow.path = borderPath.CGPath;
    midGlow.fillColor = [UIColor clearColor].CGColor;
    midGlow.lineWidth = 3.8;
    midGlow.lineCap = kCALineCapRound;
    midGlow.lineDashPattern = @[@(dashLen), @(gapLen)];
    midGlow.opacity = 0.90;
    midGlow.shadowRadius = 8.0;
    midGlow.shadowOpacity = 1.0;
    midGlow.shadowOffset = CGSizeZero;
    midGlow.actions = noActions;

    CAShapeLayer *coreTube = [CAShapeLayer layer];
    coreTube.frame = container.bounds;
    coreTube.path = borderPath.CGPath;
    coreTube.fillColor = [UIColor clearColor].CGColor;
    coreTube.lineWidth = 1.6;
    coreTube.lineCap = kCALineCapRound;
    coreTube.lineDashPattern = @[@(dashLen), @(gapLen)];
    coreTube.strokeColor = [UIColor colorWithWhite:1.0 alpha:0.95].CGColor;
    coreTube.shadowColor = [UIColor whiteColor].CGColor;
    coreTube.shadowRadius = 4.0;
    coreTube.shadowOpacity = 1.0;
    coreTube.shadowOffset = CGSizeZero;
    coreTube.actions = noActions;

    [container.layer addSublayer:outerGlow];
    [container.layer addSublayer:midGlow];
    [container.layer addSublayer:coreTube];

    objc_setAssociatedObject(self, kNeonOuterLayerKey, outerGlow, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    objc_setAssociatedObject(self, kNeonMidLayerKey, midGlow, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    objc_setAssociatedObject(self, kNeonCoreLayerKey, coreTube, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    objc_setAssociatedObject(self, kNeonPerimeterKey, @(perimeter), OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    objc_setAssociatedObject(self, kNeonHueKey, @(0.52), OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    objc_setAssociatedObject(self, kNeonPhaseKey, @(0.0), OBJC_ASSOCIATION_RETAIN_NONATOMIC);

    CADisplayLink *neonLink = [CADisplayLink displayLinkWithTarget:self selector:@selector(rr_stepNeonAt60FPS:)];
    [neonLink addToRunLoop:[NSRunLoop mainRunLoop] forMode:NSRunLoopCommonModes];
    objc_setAssociatedObject(self, kNeonDisplayLinkKey, neonLink, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
}

%new
- (void)rr_stepNeonAt60FPS:(CADisplayLink *)link {
    if (![self rr_isCurrentVisiblePage]) return;

    CAShapeLayer *outerGlow = objc_getAssociatedObject(self, kNeonOuterLayerKey);
    CAShapeLayer *midGlow = objc_getAssociatedObject(self, kNeonMidLayerKey);
    CAShapeLayer *coreTube = objc_getAssociatedObject(self, kNeonCoreLayerKey);
    if (!outerGlow || !midGlow || !coreTube) return;

    CGFloat perimeter = [objc_getAssociatedObject(self, kNeonPerimeterKey) doubleValue];
    if (perimeter <= 0.0) return;

    CGFloat hue = [objc_getAssociatedObject(self, kNeonHueKey) doubleValue];
    CGFloat phase = [objc_getAssociatedObject(self, kNeonPhaseKey) doubleValue];
    CGFloat vel = [self rr_velocity];

    CGFloat hueSpeed = 0.004 + (fabs(vel) * 0.0015);
    hue += hueSpeed;
    if (hue >= 1.0) hue -= 1.0;

    CGFloat dashSpeed = 2.2 + (fabs(vel) * 0.8);
    phase -= dashSpeed;
    if (phase < 0.0) phase += perimeter;

    UIColor *vividNeon = [UIColor colorWithHue:hue saturation:1.0 brightness:1.0 alpha:1.0];
    UIColor *brightCoreTint = [UIColor colorWithHue:hue saturation:0.35 brightness:1.0 alpha:1.0];

    [CATransaction begin];
    [CATransaction setDisableActions:YES];

    outerGlow.strokeColor = vividNeon.CGColor;
    outerGlow.shadowColor = vividNeon.CGColor;
    outerGlow.lineDashPhase = phase;

    midGlow.strokeColor = vividNeon.CGColor;
    midGlow.shadowColor = vividNeon.CGColor;
    midGlow.lineDashPhase = phase;

    coreTube.strokeColor = brightCoreTint.CGColor;
    coreTube.shadowColor = vividNeon.CGColor;
    coreTube.lineDashPhase = phase;

    [CATransaction commit];

    objc_setAssociatedObject(self, kNeonHueKey, @(hue), OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    objc_setAssociatedObject(self, kNeonPhaseKey, @(phase), OBJC_ASSOCIATION_RETAIN_NONATOMIC);
}

%new
- (void)rr_modeChanged:(UISegmentedControl *)sender {
    UIView *clockContainer = objc_getAssociatedObject(self, kClockContainerKey);
    UIView *watchContainer = objc_getAssociatedObject(self, kWatchContainerKey);
    if (!clockContainer || !watchContainer) return;

    BOOL showWatch = (sender.selectedSegmentIndex == 1);
    [UIView transitionWithView:sender.superview
                      duration:0.28
                       options:UIViewAnimationOptionTransitionFlipFromLeft
                    animations:^{
                        clockContainer.hidden = showWatch;
                        watchContainer.hidden = !showWatch;
                    }
                    completion:nil];
}

%new
- (void)rr_watchStartTapped:(UIButton *)sender {
    BOOL running = [objc_getAssociatedObject(self, kWatchRunningKey) boolValue];
    if (!running) {
        NSTimeInterval now = [NSDate timeIntervalSinceReferenceDate];
        objc_setAssociatedObject(self, kWatchStartTimeKey, @(now), OBJC_ASSOCIATION_RETAIN_NONATOMIC);
        objc_setAssociatedObject(self, kWatchRunningKey, @YES, OBJC_ASSOCIATION_RETAIN_NONATOMIC);

        [sender setTitle:@"Pause" forState:UIControlStateNormal];
        sender.backgroundColor = [UIColor colorWithRed:0.90 green:0.55 blue:0.12 alpha:0.92];

        NSTimer *watchTimer = [NSTimer scheduledTimerWithTimeInterval:0.03
                                                               target:self
                                                             selector:@selector(rr_updateWatchText)
                                                             userInfo:nil
                                                              repeats:YES];
        [[NSRunLoop mainRunLoop] addTimer:watchTimer forMode:NSRunLoopCommonModes];
        objc_setAssociatedObject(self, kWatchTimerKey, watchTimer, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    } else {
        NSTimeInterval now = [NSDate timeIntervalSinceReferenceDate];
        NSTimeInterval start = [objc_getAssociatedObject(self, kWatchStartTimeKey) doubleValue];
        NSTimeInterval acc = [objc_getAssociatedObject(self, kWatchAccumulatedKey) doubleValue];
        acc += (now - start);

        objc_setAssociatedObject(self, kWatchAccumulatedKey, @(acc), OBJC_ASSOCIATION_RETAIN_NONATOMIC);
        objc_setAssociatedObject(self, kWatchRunningKey, @NO, OBJC_ASSOCIATION_RETAIN_NONATOMIC);

        NSTimer *watchTimer = objc_getAssociatedObject(self, kWatchTimerKey);
        if (watchTimer) {
            [watchTimer invalidate];
            objc_setAssociatedObject(self, kWatchTimerKey, nil, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
        }

        [sender setTitle:@"Start" forState:UIControlStateNormal];
        sender.backgroundColor = [UIColor colorWithRed:0.18 green:0.75 blue:0.35 alpha:0.92];
        [self rr_updateWatchText];
    }
}

%new
- (void)rr_watchResetTapped:(UIButton *)sender {
    objc_setAssociatedObject(self, kWatchRunningKey, @NO, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    objc_setAssociatedObject(self, kWatchAccumulatedKey, @(0.0), OBJC_ASSOCIATION_RETAIN_NONATOMIC);

    NSTimer *watchTimer = objc_getAssociatedObject(self, kWatchTimerKey);
    if (watchTimer) {
        [watchTimer invalidate];
        objc_setAssociatedObject(self, kWatchTimerKey, nil, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    }

    UIButton *startBtn = objc_getAssociatedObject(self, kWatchStartBtnKey);
    if (startBtn) {
        [startBtn setTitle:@"Start" forState:UIControlStateNormal];
        startBtn.backgroundColor = [UIColor colorWithRed:0.18 green:0.75 blue:0.35 alpha:0.92];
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

    NSTimeInterval total = [objc_getAssociatedObject(self, kWatchAccumulatedKey) doubleValue];
    BOOL running = [objc_getAssociatedObject(self, kWatchRunningKey) boolValue];
    if (running) {
        NSTimeInterval start = [objc_getAssociatedObject(self, kWatchStartTimeKey) doubleValue];
        total += ([NSDate timeIntervalSinceReferenceDate] - start);
    }

    NSInteger mins = (NSInteger)(total / 60.0);
    NSInteger secs = (NSInteger)fmod(total, 60.0);
    NSInteger hundredths = (NSInteger)fmod(total * 100.0, 100.0);
    watchLabel.text = [NSString stringWithFormat:@"%02ld:%02ld.%02ld", (long)mins, (long)secs, (long)hundredths];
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
}

%new
- (void)rr_scheduleAutoSpinAfterDelay {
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
    [self rr_setVelocity:0.45];
    [self rr_ensureDisplayLinkRunning];
}

%new
- (void)rr_ensureDisplayLinkRunning {
    CADisplayLink *existingLink = objc_getAssociatedObject(self, kDisplayLinkKey);
    if (!existingLink) {
        objc_setAssociatedObject(self, kLastFrameTimeKey, @(CACurrentMediaTime()), OBJC_ASSOCIATION_RETAIN_NONATOMIC);
        CADisplayLink *link = [CADisplayLink displayLinkWithTarget:self selector:@selector(rr_stepAnimation:)];
        [link addToRunLoop:[NSRunLoop mainRunLoop] forMode:NSRunLoopCommonModes];
        objc_setAssociatedObject(self, kDisplayLinkKey, link, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    }
}

%new
- (void)rr_layoutRadialIcons {
    if ([self rr_isDock]) return;

    NSArray *iconViews = objc_getAssociatedObject(self, kCachedIconsKey);
    if (!iconViews || iconViews.count == 0) {
        [self rr_refreshIconCache];
        iconViews = objc_getAssociatedObject(self, kCachedIconsKey);
    }

    NSUInteger count = iconViews.count;
    if (count == 0) return;

    CGFloat width = self.bounds.size.width;
    CGFloat height = self.bounds.size.height;
    if (width <= 0 || height <= 0) return;

    CGPoint center = CGPointMake(width * 0.5, height * 0.5);
    CGFloat radius = MIN(width, height) * 0.42;
    CGFloat baseAngle = [self rr_angle];
    CGFloat step = (2.0 * M_PI) / (CGFloat)count;

    CGFloat circumference = 2.0 * M_PI * radius;
    CGFloat iconWidth = ((UIView *)iconViews.firstObject).bounds.size.width;
    CGFloat scale = 1.0;
    if (iconWidth > 0 && (iconWidth * count) > (circumference * 0.85)) {
        scale = (circumference * 0.85) / (iconWidth * count);
        scale = MAX(0.55, MIN(1.0, scale));
    }

    [CATransaction begin];
    [CATransaction setDisableActions:YES];

    for (NSUInteger i = 0; i < count; i++) {
        UIView *iconView = iconViews[i];
        CGFloat theta = baseAngle + (i * step) - M_PI_2;

        CGFloat x = center.x + radius * cos(theta);
        CGFloat y = center.y + radius * sin(theta);

        CGFloat rotation = theta + M_PI_2;
        CGAffineTransform transform = CGAffineTransformMakeRotation(rotation);
        if (scale < 0.999) {
            transform = CGAffineTransformScale(transform, scale, scale);
        }

        CALayer *iconLayer = iconView.layer;
        iconLayer.position = CGPointMake(x, y);
        iconLayer.affineTransform = transform;
    }

    [CATransaction commit];
}

%new
- (void)rr_handlePan:(UIPanGestureRecognizer *)gesture {
    CGPoint center = CGPointMake(self.bounds.size.width * 0.5, self.bounds.size.height * 0.5);
    CGPoint location = [gesture locationInView:self];
    CGPoint velocity = [gesture velocityInView:self];

    CGFloat dx = location.x - center.x;
    CGFloat dy = location.y - center.y;
    CGFloat distSq = dx * dx + dy * dy;

    if (gesture.state == UIGestureRecognizerStateBegan) {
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

    CFTimeInterval now = CACurrentMediaTime();
    CFTimeInterval last = [objc_getAssociatedObject(self, kLastFrameTimeKey) doubleValue];
    CFTimeInterval dt = (last > 0.0) ? (now - last) : (1.0 / 60.0);
    if (dt <= 0.0 || dt > 0.1) dt = 1.0 / 60.0;
    objc_setAssociatedObject(self, kLastFrameTimeKey, @(now), OBJC_ASSOCIATION_RETAIN_NONATOMIC);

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
        [self rr_setVelocity:0.0];
        [self rr_scheduleAutoSpinAfterDelay];
        return;
    }

    [self rr_setAngle:[self rr_angle] + vel * dt];
    [self rr_setVelocity:vel * pow(0.94, dt * 60.0)];
    [self rr_layoutRadialIcons];
}

%end
