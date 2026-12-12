/*
 * Copyright (c) Meta Platforms, Inc. and affiliates.
 *
 * Licensed under the Apache License, Version 2.0 (the "License");
 * you may not use this file except in compliance with the License.
 * You may obtain a copy of the License at
 *
 *     http://www.apache.org/licenses/LICENSE-2.0
 *
 * Unless required by applicable law or agreed to in writing, software
 * distributed under the License is distributed on an "AS IS" BASIS,
 * WITHOUT WARRANTIES OR CONDITIONS OF ANY KIND, either express or implied.
 * See the License for the specific language governing permissions and
 * limitations under the License.
 */

#import "DEColorPickerController.h"

#import <algorithm>

#import <DYDesktop/DYContainerView+Subclass.h>
#import <DYDesktop/DYView.h>
#import <DYDesktop/DYViewController.h>
#import <DYLayout/DYLayout.h>
#import <FBColorPickerKit/ColorPickerFileReader.h>
#import <FBColorPickerKit/FBColorChooserViewController.h>
#import <FBColorPickerKit/FBColorPicker.h>
#import <Inspector/DEColorTabItem.h>
#import <Inspector/DEColorTabView.h>
#import <Inspector/DEGradientEditorView.h>
#import <Inspector/DEUnmanagedColorPicker.h>
#import <Model/DETypeInfo.h>
#import <Model/DEValue.h>
#import <Model/DEValueType.h>
#import <OrigamiStyles/NSColor+DEColors.h>
#import <Utils/DESafeAccess.h>
#import <Utils/DSetterDefines.h>
#import <ViewUtils/DEPopover.h>

NS_ASSUME_NONNULL_BEGIN

static NSString *const kStoredGradientTabIndexOptionForColorPickerKey =
  @"com.origami.color_picker.gradient_preferred_index_tab";

static const CGFloat kPickerTabHeight = 400;
static const CGFloat kMaxPopoverHeight = 620;
static const CGFloat kTabBarHeight = 36;

/// The mode determines how the picker was invoked and where color changes should be routed.
typedef NS_ENUM(NSUInteger, DEColorPickerMode) {
  /// Full tabbed picker (Solid/Gradient tabs). Color changes go to delegate.
  DEColorPickerModeFullPicker,
  /// Solid-only picker for SolidOnly subtype. Color changes go to delegate.
  DEColorPickerModeSolidOnly,
  /// Solid picker for editing a gradient stop. Color changes go to gradient editor.
  DEColorPickerModeGradientStop,
};

@interface _DESolidTabContainerView : DYContainerView
@end

@implementation _DESolidTabContainerView

- (instancetype)initWithFrame:(NSRect)frameRect
{
  self = [super initWithFrame:frameRect];
  if (!self) {
    return nil;
  }

  self.root.direction = DYContainerDirectionVertical;
  return self;
}

- (void)setFrame:(NSRect)frame
{
  [super setFrame:frame];
  self.rootView.frame = self.bounds;
}

@end

struct _DESolidPickerComponents {
  _DESolidTabContainerView *containerView;
  DEUnmanagedColorPicker *colorPicker;
  FBColorPicker *systemPicker;
};

@interface DEColorPickerController () <DEColorTabViewDelegate,
                                       DEGradientEditorViewDelegate,
                                       DEUnmanagedColorPickerDelegate,
                                       FBColorPickerDelegate,
                                       NSPopoverDelegate>
@end

@implementation DEColorPickerController {
  DEUnmanagedColorPicker *_unmanagedColorPicker;
  FBColorPicker *_systemColorPicker;
  DEColorTabView *_tabView;
  DEGradientEditorView *_gradientEditorView;
  NSScrollView *_gradientScrollView;
  DEColorTabItem *_solidTabItem;
  DEColorTabItem *_gradientTabItem;
  NSUInteger _lastSelectedTabIndex;

  // Solid color popover (reused for gradient stop editing and solid-only ports)
  DEPopover *_solidPopover;
  DEUnmanagedColorPicker *_solidPopoverColorPicker;
  FBColorPicker *_solidPopoverSystemPicker;
  NSUInteger _solidPopoverStopIndex;

  DEColorPickerMode _mode;

  // Gradient stop editing
  NSUInteger _editingStopIndex;

  // Event monitors for click handling
  id _solidPopoverClickMonitor;
  id _solidPopoverKeyMonitor;

  // Flag to indicate if closing the solid popover should also close the main popover
  BOOL _cascadeCloseToMainPopover;
}

- (void)setPopover:(nullable NSPopover *)popover
{
  _popover = popover;
  _popover.delegate = self;
}

+ (instancetype)sharedColorPicker
{
  static DEColorPickerController *colorPicker;
  static dispatch_once_t onceToken;
  dispatch_once(&onceToken, ^{
    colorPicker = [[DEColorPickerController alloc] initWithNibName:nil bundle:nil];
  });
  return colorPicker;
}

+ (void)refreshDocumentGradients
{
  [[self sharedColorPicker] refreshDocumentGradients];
}

+ (void)refreshDocumentColors
{
  [[self sharedColorPicker] refreshDocumentColors];
}

- (DEUnmanagedColorPicker *)_createAndConfigureUnmanagedColorPickerWithFrame:(NSRect)frame
{
  DEUnmanagedColorPicker *unmanagedColorPicker = [[DEUnmanagedColorPicker alloc] initWithFrame:frame];
  unmanagedColorPicker.delegate = self;
  unmanagedColorPicker.autoresizingMask = NSViewWidthSizable | NSViewHeightSizable;
  return unmanagedColorPicker;
}

- (_DESolidPickerComponents)_createSolidPickerComponentsWithHeight:(CGFloat)totalHeight
{
  const CGFloat colorPickerHeight = 240;
  const CGFloat systemColorsHeight = totalHeight - colorPickerHeight - 1;

  _DESolidTabContainerView *containerView =
    [[_DESolidTabContainerView alloc] initWithFrame:NSMakeRect(0, 0, 300, totalHeight)];
  DYContainer *root = containerView.root;

  // Unmanaged color picker
  DEUnmanagedColorPicker *colorPicker =
    [[DEUnmanagedColorPicker alloc] initWithFrame:NSMakeRect(0, 0, 300, colorPickerHeight)];
  colorPicker.delegate = self;

  DYNode *colorPickerNode = [DYNode newWithView:colorPicker];
  colorPickerNode.size = [DYSize W:DYDimension.Grow H:[DYDimension Fixed:colorPickerHeight]];
  [root addChild:colorPickerNode];

  // Horizontal divider
  DYView *divider = [DYView new];
  divider.wantsLayer = YES;
  divider.layer.backgroundColor = [NSColor deUIBlack15].CGColor;

  DYNode *dividerNode = [DYNode newWithView:divider];
  dividerNode.size = [DYSize W:DYDimension.Grow H:[DYDimension Fixed:1.]];
  [root addChild:dividerNode];

  // System color picker
  FBColorPicker *systemPicker = [FBColorPicker new];
  systemPicker.delegate = self;
  NSView *systemColorsView = [systemPicker colorPickerView];

  DYNode *systemColorsNode = [DYNode newWithView:(id<DYViewProtocol>)systemColorsView];
  systemColorsNode.size = [DYSize W:DYDimension.Grow H:[DYDimension Fixed:systemColorsHeight]];
  [root addChild:systemColorsNode];

  return {containerView, colorPicker, systemPicker};
}

- (NSView *)_createSolidTabContainerView
{
  const CGFloat totalHeight = 450;
  _DESolidPickerComponents components = [self _createSolidPickerComponentsWithHeight:totalHeight];
  _unmanagedColorPicker = components.colorPicker;
  _systemColorPicker = components.systemPicker;
  return components.containerView;
}

- (DEColorTabView *)_createAndConfigureTabView
{
  const NSRect baseFrame = NSMakeRect(0, 0, 300, 450);

  NSArray<DEColorTabItem *> *tabItems = @[];

  NSView *solidTabContainerView = [self _createSolidTabContainerView];
  _solidTabItem = [[DEColorTabItem alloc] initWithView:solidTabContainerView title:@"Solid" iconName:nil];

  _gradientEditorView = [[DEGradientEditorView alloc] initWithFrame:NSMakeRect(0, 0, 300, kPickerTabHeight)];
  _gradientEditorView.delegate = self;

  _gradientScrollView = [[NSScrollView alloc] initWithFrame:NSMakeRect(0, 0, 300, kPickerTabHeight)];
  _gradientScrollView.documentView = _gradientEditorView;
  _gradientScrollView.hasVerticalScroller = YES;
  _gradientScrollView.hasHorizontalScroller = NO;
  _gradientScrollView.autohidesScrollers = YES;
  _gradientScrollView.drawsBackground = NO;

  _gradientTabItem = [[DEColorTabItem alloc] initWithView:_gradientScrollView title:@"Gradient" iconName:nil];

  if (_solidTabItem && _gradientTabItem) {
    tabItems = @[ _solidTabItem, _gradientTabItem ];
  }
  NSString *storageKey = kStoredGradientTabIndexOptionForColorPickerKey;

  DEColorTabView *tabView = [[DEColorTabView alloc] initWithFrame:baseFrame tabItems:tabItems];
  tabView.autoresizingMask = NSViewWidthSizable | NSViewHeightSizable;

  // Restore previously selected tab
  NSUserDefaults *userDefaults = [NSUserDefaults standardUserDefaults];
  int selectedIndex = static_cast<int>([userDefaults integerForKey:storageKey]);
  tabView.indexSelected = std::clamp(selectedIndex, 0, 1);
  _lastSelectedTabIndex = tabView.indexSelected;
  [self _updateUIForItemSelected:tabItems[tabView.indexSelected]];

  return tabView;
}

- (void)_configureColorPicker
{
  _tabView = [self _createAndConfigureTabView];
  _tabView.delegate = self;
  self.view.frame = {self.view.frame.origin, _tabView.frame.size};

  [self.view addSubview:_tabView];
}

- (void)loadView
{
  self.view = [[NSView alloc] initWithFrame:NSZeroRect];
}

- (void)viewDidLoad
{
  [super viewDidLoad];
  [self _configureColorPicker];
}

- (void)_updateUIForItemSelected:(nonnull DEColorTabItem *)tabItem
{
  [self.popover setContentSize:tabItem.preferredSize];
  self.view.frame = {self.view.frame.origin, tabItem.preferredSize};
}

- (void)_selectTabAtIndex:(NSUInteger)index
{
  DEColorTabItem *tabItem = (index == 0) ? _solidTabItem : _gradientTabItem;
  _tabView.indexSelected = index;
  _lastSelectedTabIndex = index;
  if (tabItem) {
    [self _updateUIForItemSelected:tabItem];
  }
}

#pragma mark - DEColorTabViewDelegate

- (void)tabItemSelected:(nonnull DEColorTabItem *)tabItem atIndex:(NSUInteger)index
{
  NSUInteger previousIndex = _lastSelectedTabIndex;

  if (previousIndex == 0 && index == 1) {
    [_gradientEditorView resetGradientWithSolidColor:_color];
  } else if (previousIndex == 1 && index == 0) {
    _mode = DEColorPickerModeFullPicker;
    NSColor *firstColor = _gradientEditorView.firstStopColor;
    if (firstColor) {
      _color = firstColor;
      _unmanagedColorPicker.color = [DEValue valueWithColor:firstColor];
      _systemColorPicker.color = firstColor;
      [_delegate colorChanged:self color:firstColor];
    }
  }

  _lastSelectedTabIndex = index;

  [self _updateUIForItemSelected:tabItem];
  [self _dismissSolidPopover];

  [[NSUserDefaults standardUserDefaults] setInteger:index forKey:kStoredGradientTabIndexOptionForColorPickerKey];
}

#pragma mark - DEUnmanagedColorPickerDelegate

- (void)colorChanged:(nonnull DEUnmanagedColorPicker *)control value:(nonnull DEValue *)value
{
  NSColor *newColor = value.colorValue;

  switch (_mode) {
    case DEColorPickerModeGradientStop:
      [_gradientEditorView updateStopColor:newColor atIndex:_editingStopIndex];
      [_solidPopoverSystemPicker setColor:newColor];
      return;

    case DEColorPickerModeSolidOnly:
      _color = newColor;
      [_solidPopoverSystemPicker setColor:newColor];
      [_delegate colorChanged:self color:newColor];
      return;

    case DEColorPickerModeFullPicker:
    default:
      _color = newColor;
      [_systemColorPicker setColor:newColor];
      [_delegate colorChanged:self color:newColor];
      return;
  }
}

#pragma mark - FBColorPickerDelegate

- (void)colorPicker:(nonnull FBColorPicker *)chooserView choseNewColor:(nonnull NSColor *)newColor
{
  switch (_mode) {
    case DEColorPickerModeGradientStop:
      // Update the gradient stop and sync to the solid popover's unmanaged picker
      [_gradientEditorView updateStopColor:newColor atIndex:_editingStopIndex];
      _solidPopoverColorPicker.color = [DEValue valueWithColor:newColor];
      return;

    case DEColorPickerModeSolidOnly:
      // Update color and sync to the solid popover's unmanaged picker
      _color = newColor;
      _solidPopoverColorPicker.color = [DEValue valueWithColor:newColor];
      [_delegate colorChanged:self color:newColor];
      return;

    case DEColorPickerModeFullPicker:
    default:
      // Original behavior for full picker
      _color = newColor;
      _unmanagedColorPicker.color = [DEValue valueWithColor:newColor];
      [_delegate colorChanged:self color:newColor];
      return;
  }
}

- (NSArray<NSDictionary *> *)documentColorsForColorPicker:(FBColorPicker *)picker
{
  if (const auto gradientDelegate = DESafeCastToProtocol(_delegate, DEPopoverGradientColorPickerDelegate)) {
    NSArray<DEValue *> *colors = [[gradientDelegate documentColorProviderForColorPicker:self] documentColors] ?: @[];
    NSMutableArray<NSDictionary *> *result = [NSMutableArray arrayWithCapacity:colors.count];
    for (DEValue *value in colors) {
      NSColor *color = value.colorValue;
      if (color) {
        NSColor *rgbColor = [color colorUsingColorSpace:[NSColorSpace sRGBColorSpace]];
        NSDictionary *dict = @{
          @"r" : @(static_cast<int>(roundf([rgbColor redComponent] * 255))),
          @"g" : @(static_cast<int>(roundf([rgbColor greenComponent] * 255))),
          @"b" : @(static_cast<int>(roundf([rgbColor blueComponent] * 255))),
          @"a" : @([rgbColor alphaComponent]),
        };
        [result addObject:dict];
      }
    }
    return result;
  }
  return @[];
}

- (void)colorPicker:(FBColorPicker *)picker didSaveDocumentColor:(NSColor *)color
{
  if (const auto gradientDelegate = DESafeCastToProtocol(_delegate, DEPopoverGradientColorPickerDelegate)) {
    DEValue *colorValue = [DEValue valueWithColor:color];
    [[gradientDelegate documentColorProviderForColorPicker:self] saveDocumentColor:colorValue];
  }

  // Refresh all pickers so document colors stay in sync
  [_systemColorPicker refreshDocumentColors];
  [_solidPopoverSystemPicker refreshDocumentColors];
}

- (void)colorPicker:(FBColorPicker *)picker didDeleteDocumentColorAtIndex:(NSUInteger)index
{
  if (const auto gradientDelegate = DESafeCastToProtocol(_delegate, DEPopoverGradientColorPickerDelegate)) {
    [[gradientDelegate documentColorProviderForColorPicker:self] deleteDocumentColorAtIndex:index];
  }

  // Refresh all pickers so document colors stay in sync
  [_systemColorPicker refreshDocumentColors];
  [_solidPopoverSystemPicker refreshDocumentColors];
}

- (void)setColor:(NSColor *)color
{
  DSetterReturnIfEqualObjects(color, _color);
  _color = color;

  [self _selectTabAtIndex:0];
  _unmanagedColorPicker.color = [DEValue valueWithColor:color];
  _systemColorPicker.color = color;
}

- (void)setValue:(nullable DEValue *)value
{
  if (!value) {
    return;
  }

  _value = [value copy];
  NSColor *colorValue = value.colorValue;
  if (colorValue) {
    _color = colorValue;
  }

  const auto gradientColor = value.gradientColorValue;
  if (gradientColor.type == diamond::engine::GradientColorType::NONE) {
    [self _selectTabAtIndex:0];
    _unmanagedColorPicker.color = [DEValue valueWithColor:_color];
    _systemColorPicker.color = _color;
  } else {
    _gradientValue = [value copy];
    [self _selectTabAtIndex:1];
    [_gradientEditorView updateWithGradientColor:gradientColor];
  }
}

- (void)viewWillAppear
{
  [super viewWillAppear];
  _unmanagedColorPicker.color = [DEValue valueWithColor:_color];
  _systemColorPicker.color = _color;

  NSArray<DEValue *> *gradients = [self documentGradientsForGradientEditorView:_gradientEditorView];
  if (gradients == nil) {
    gradients = @[];
  }

  [_gradientEditorView setDocumentGradients:gradients];

  [_systemColorPicker setDocumentColorsEnabled:YES];
  [_systemColorPicker refreshDocumentColors];
}

#pragma mark - DEGradientEditorViewDelegate

- (void)gradientEditorView:(DEGradientEditorView *)view
         didUpdateGradient:(const diamond::engine::GradientColor &)gradientColor
{
  DEValue *gradientValue = [DEValue valueWithGradientColor:gradientColor];
  if (const auto gradientDelegate = DESafeCastToProtocol(_delegate, DEPopoverGradientColorPickerDelegate)) {
    [gradientDelegate gradientColorChanged:self value:gradientValue];
  }
}

- (void)gradientEditorView:(DEGradientEditorView *)view
      didSelectStopAtIndex:(NSUInteger)index
                 withColor:(NSColor *)color
{
  _editingStopIndex = index;

  if (_solidPopover.shown && _mode == DEColorPickerModeGradientStop) {
    _solidPopoverColorPicker.color = [DEValue valueWithColor:color];
  }
}

- (void)gradientEditorView:(DEGradientEditorView *)view didChangePreferredHeight:(CGFloat)preferredHeight
{
  CGFloat maxContentHeight = kMaxPopoverHeight - kTabBarHeight;
  CGFloat contentHeight = std::min(preferredHeight, maxContentHeight);

  _gradientEditorView.frame = NSMakeRect(0, 0, 300, preferredHeight);

  CGSize newSize = {300, contentHeight + kTabBarHeight};
  _gradientTabItem.preferredSize = newSize;

  if (_lastSelectedTabIndex == 1) {
    [self.popover setContentSize:newSize];
    self.view.frame = {self.view.frame.origin, newSize};
  }
}

- (void)gradientEditorView:(DEGradientEditorView *)view didSaveDocumentGradient:(DEValue *)gradientValue
{
  if (const auto gradientDelegate = DESafeCastToProtocol(_delegate, DEPopoverGradientColorPickerDelegate)) {
    [[gradientDelegate documentColorProviderForColorPicker:self] saveDocumentGradient:gradientValue];
  }
}

- (void)gradientEditorView:(DEGradientEditorView *)view didDeleteDocumentGradientAtIndex:(NSUInteger)index
{
  if (const auto gradientDelegate = DESafeCastToProtocol(_delegate, DEPopoverGradientColorPickerDelegate)) {
    [[gradientDelegate documentColorProviderForColorPicker:self] deleteDocumentGradientAtIndex:index];
  }
}

- (void)gradientEditorViewDidDeselectAllStops:(DEGradientEditorView *)view
{
  [self _dismissSolidPopover];
}

- (NSArray<DEValue *> *)documentGradientsForGradientEditorView:(DEGradientEditorView *)view
{
  if (const auto gradientDelegate = DESafeCastToProtocol(_delegate, DEPopoverGradientColorPickerDelegate)) {
    return [[gradientDelegate documentColorProviderForColorPicker:self] documentGradients] ?: @[];
  }
  return @[];
}

- (void)refreshDocumentGradients
{
  [_gradientEditorView refreshDocumentGradients];
}

- (void)refreshDocumentColors
{
  [_systemColorPicker refreshDocumentColors];
  [_solidPopoverSystemPicker refreshDocumentColors];
}

- (void)gradientEditorView:(DEGradientEditorView *)view
  didClickColorWellAtIndex:(NSUInteger)index
                 withColor:(NSColor *)color
                  fromView:(NSView *)colorWellView
{
  _mode = DEColorPickerModeGradientStop;
  _editingStopIndex = index;

  NSView *popoverContentView = self.view.window.contentView;
  [self _showSolidPopoverWithColor:color
                          fromView:popoverContentView
                            inRect:popoverContentView.bounds
                     preferredEdge:NSRectEdgeMinX];
}

#pragma mark - NSPopoverDelegate

- (void)popoverDidClose:(NSNotification *)notification
{
  if (notification.object == _solidPopover) {
    [self _removeSolidPopoverEventMonitors];
    _solidPopoverStopIndex = NSNotFound;
    // Only close the main popover when explicitly requested (e.g., ESC key or clicking outside both popovers).
    // This allows the solid popover to close independently when toggling handles or switching tabs.
    if (_cascadeCloseToMainPopover) {
      _cascadeCloseToMainPopover = NO;
      [_popover performClose:nil];
    }
  }
}

#pragma mark - Solid Popover

- (void)_dismissSolidPopover
{
  if (_solidPopover.shown) {
    [_solidPopover performClose:nil];
  }

  _solidPopoverStopIndex = NSNotFound;
}

- (void)_createSolidPopover
{
  const CGFloat totalHeight = 450;

  _DESolidPickerComponents components = [self _createSolidPickerComponentsWithHeight:totalHeight];
  _solidPopoverColorPicker = components.colorPicker;
  _solidPopoverSystemPicker = components.systemPicker;

  DYViewController *contentVC = [[DYViewController alloc] init];
  contentVC.backgroundColor = [NSColor deColorPickerBgColor];
  contentVC.root.direction = DYContainerDirectionVertical;

  [contentVC.view addSubview:components.containerView];
  components.containerView.frame = NSMakeRect(0, 0, 300, totalHeight);

  _solidPopover = [DEPopover new];
  _solidPopover.contentViewController = contentVC;
  _solidPopover.contentSize = NSMakeSize(300, totalHeight);
  _solidPopover.behavior = NSPopoverBehaviorSemitransient;
  _solidPopover.delegate = self;
}

- (NSEvent *)_handleClickMonitorEvent:(NSEvent *)event
{
  // If the mouse event is inside either popover, we pass the event through so the interaction can be processed.
  NSPoint mouseLocation = [NSEvent mouseLocation];

  NSWindow *solidPopoverWindow = _solidPopover.contentViewController.view.window;
  if (solidPopoverWindow && NSPointInRect(mouseLocation, solidPopoverWindow.frame)) {
    return event;
  }

  NSWindow *mainPopoverWindow = _popover.contentViewController.view.window;
  if (mainPopoverWindow && NSPointInRect(mouseLocation, mainPopoverWindow.frame)) {
    return event;
  }

  // Clicking outside both popovers should close both popovers.
  _cascadeCloseToMainPopover = YES;
  [self _dismissSolidPopover];
  return event;
}

- (nullable NSEvent *)_handleKeyMonitorEvent:(NSEvent *)event
{
  // ESC key should close both popovers.
  // Otherwise, we pass the event through.
  if (event.keyCode == 53) {
    _cascadeCloseToMainPopover = YES;
    [self _dismissSolidPopover];
    return nil;
  }

  return event;
}

- (void)_installSolidPopoverEventMonitors
{
  if (_solidPopoverClickMonitor) {
    return;
  }

  auto __weak weakSelf = self;

  _solidPopoverClickMonitor =
    [NSEvent addLocalMonitorForEventsMatchingMask:NSEventMaskLeftMouseDown
                                          handler:^NSEvent *(NSEvent *event) {
                                            return [weakSelf _handleClickMonitorEvent:event] ?: event;
                                          }];

  _solidPopoverKeyMonitor =
    [NSEvent addLocalMonitorForEventsMatchingMask:NSEventMaskKeyDown
                                          handler:^NSEvent *(NSEvent *event) {
                                            return [weakSelf _handleKeyMonitorEvent:event] ?: event;
                                          }];
}

- (void)_removeSolidPopoverEventMonitors
{
  if (_solidPopoverClickMonitor) {
    [NSEvent removeMonitor:_solidPopoverClickMonitor];
    _solidPopoverClickMonitor = nil;
  }

  if (_solidPopoverKeyMonitor) {
    [NSEvent removeMonitor:_solidPopoverKeyMonitor];
    _solidPopoverKeyMonitor = nil;
  }
}

- (void)_showSolidPopoverWithColor:(NSColor *)color
                          fromView:(NSView *)view
                            inRect:(NSRect)rect
                     preferredEdge:(NSRectEdge)edge
{
  if (!_solidPopover) {
    [self _createSolidPopover];
  }

  _solidPopoverColorPicker.color = [DEValue valueWithColor:color];
  _solidPopoverSystemPicker.color = color;

  [_solidPopoverSystemPicker setDocumentColorsEnabled:YES];
  [_solidPopoverSystemPicker refreshDocumentColors];

  if (_solidPopover.shown) {
    // If the same stop was clicked, we can dismiss the popover.
    // If a different stop was clicked, we update the popover's color but keep it open.
    if (_editingStopIndex == _solidPopoverStopIndex) {
      [self _dismissSolidPopover];
      return;
    }
    _solidPopoverStopIndex = _editingStopIndex;
    return;
  }

  _solidPopoverStopIndex = _editingStopIndex;
  [_solidPopover showRelativeToRect:rect ofView:view preferredEdge:edge];
  [self _installSolidPopoverEventMonitors];
}

- (void)showFromView:(NSView *)view
{
  BOOL solidColorOnly = _typeInfo && DEValueTypeIsSolidOnlyColor(_typeInfo.type, _typeInfo.subtype);

  if (solidColorOnly) {
    _mode = DEColorPickerModeSolidOnly;
    [self _showSolidPopoverWithColor:_color fromView:view inRect:view.bounds preferredEdge:NSRectEdgeMaxX];
  } else {
    _mode = DEColorPickerModeFullPicker;
    [self _showFullPickerFromView:view];
  }
}

- (void)_showFullPickerFromView:(NSView *)view
{
  if (!_popover.shown) {
    [_popover showRelativeToRect:view.frame ofView:view.superview preferredEdge:NSRectEdgeMaxX];
  } else {
    [_popover close];
  }
}

@end

NS_ASSUME_NONNULL_END
