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

#import "DEEditorWindow.h"

#import <objc/runtime.h>

#import <QuartzCore/QuartzCore.h>

#import <DEReportObjC/DEReportObjC.h>
#import <EditorLib/DEEditorThemeFrame.h>
#import <EditorLib/DEEditorWindowChild.h>
#import <DiamondPreferences/DEPreferences.h>
#import <Utils/DSetterDefines.h>

#import "DEEditorWindowController+ChildWindows.h"

@interface NSView (NSTitlebarBackgroundView)
- (void)_configureAsEffectView;
- (void)_configureAsEmpty;
@end

static void makeClear(id self, SEL _cmd)
{
  [self _configureAsEffectView];
  NSVisualEffectView *effectView = [self valueForKey:@"_effectView"];
  // This makes it slightly darker in dark mode and just looks better
  effectView.material = NSVisualEffectMaterialWindowBackground;
}

@interface NSWindow (Private)
+ (Class)frameViewClassForStyleMask:(NSWindowStyleMask)arg1;
- (id)_gestureRecognizersStartingWithView:(id)arg1 onEvent:(id)arg2 requireAcceptsFirstMouse:(BOOL)arg3;
- (DEEditorThemeFrame *)_themeFrame;
@end

@implementation DEEditorWindow {
  NSHashTable *_duplicationWindows;
}

- (BOOL)makeFirstResponder:(NSResponder *)responder
{
  DEEditorWindowController *windowController = self.windowController;
  responder = [windowController firstResponderWillChange:responder];
  return [super makeFirstResponder:responder];
}

- (void)setInterfaceHidden:(BOOL)interfaceHidden
{
  DSetterReturnIfSameValue(_interfaceHidden, interfaceHidden);
  _interfaceHidden = interfaceHidden;
  DEEditorThemeFrame *themeFrame = [self _themeFrame];
  themeFrame.smallTitleBar = interfaceHidden;
}

- (void)addChildWindow:(NSWindow *)childWin ordered:(NSWindowOrderingMode)place
{
  [super addChildWindow:childWin ordered:place];

  // Add the child window controller to our editor window controllers, if it conforms to our
  // protocol and is not already in our array.
  if ([childWin.windowController conformsToProtocol:@protocol(DEEditorWindowChild)] &&
      ![_editorWindowChildren containsObject:childWin.windowController]) {
    NSMutableArray<id<DEEditorWindowChild>> *m = [_editorWindowChildren ?: @[] mutableCopy];
    [m addObject:childWin.windowController];
    _editorWindowChildren = [m copy];
  }

  // macOS may have inserted a duplication window wrapping our window instead of our actual window,
  // so we have to check to see if we have to check for when to actually add this again as a child.
  [self checkDuplicationWindows];
}

- (void)removeChildWindow:(NSWindow *)childWin
{
  [super removeChildWindow:childWin];

  // Remove the child window controller from our editor window controllers, if it conforms to our
  // protocol and is in our array.
  if ([childWin.windowController conformsToProtocol:@protocol(DEEditorWindowChild)] &&
      [_editorWindowChildren containsObject:childWin.windowController]) {
    NSMutableArray<id<DEEditorWindowChild>> *m = [_editorWindowChildren ?: @[] mutableCopy];
    [m removeObject:childWin.windowController];
    _editorWindowChildren = [m copy];
  }
}

- (void)checkDuplicationWindows
{
  DECReportMustFixIfNotMainThread();

  // Avoid multiple checks on this by only starting if we are not tracking any duplication windows.
  if (_duplicationWindows == nil) {
    [self _checkDuplicationWindows];
  }
}

- (void)_checkDuplicationWindows
{
  DECReportMustFixIfNotMainThread();

  // Build a weak hash table containing all the current _NSDuplicateDocumentAnimationProjectionWindow
  // windows, which are used by macOS to animate the duplication process, so that we can keep this
  // hash table and check it to know whether it is done.
  NSHashTable *currentDuplicationWindows = [NSHashTable weakObjectsHashTable];
  for (NSWindow *childWindow in self.childWindows) {
    // Check for part of the _NSDuplicateDocumentAnimationProjectionWindow class name.
    if ([NSStringFromClass([childWindow class]) containsString:@"DuplicateDocument"]) {
      [currentDuplicationWindows addObject:childWindow];
    }
  }

  // Whether we need to dispatch async to main again to check for when these windows are released.
  BOOL shouldScheduleCheckOnNextFrame = NO;

  if (currentDuplicationWindows.count) {
    // We found duplication windows currently as children of this window, so we should save them
    // for the next check and schedule a check.
    _duplicationWindows = currentDuplicationWindows;
    shouldScheduleCheckOnNextFrame = YES;
  } else if (_duplicationWindows.allObjects.count) {
    // Nothing found currently as a child, but we previously found some that are still not released.
    // Keep what we have and schedule a check.
    shouldScheduleCheckOnNextFrame = YES;
  } else if (_duplicationWindows != nil) {
    // Previous duplication windows were found (hence existence of table), but have all been
    // released (hence zero count), so we can now manually call addChildWindow:ordered: on all
    // the editor window children to make sure that they are actually children.
    [_editorWindowChildren enumerateObjectsUsingBlock:^(id<DEEditorWindowChild> child, NSUInteger idx, BOOL *stop) {
      NSWindow *childWindow = [child editorWindowChildWindow];
      [super addChildWindow:childWindow ordered:NSWindowAbove];
    }];
    // Nil out our hash table to indicate that we have handled it and there is nothing to do.
    _duplicationWindows = nil;
  }

  // If we need to schedule a check, dispatch async to main again. Generally this is done in a few frames.
  if (shouldScheduleCheckOnNextFrame) {
    auto __weak weakSelf = self;
    dispatch_async(dispatch_get_main_queue(), ^{
      [weakSelf _checkDuplicationWindows];
    });
  }
}

// Private macOS API, but couldn't figure out another way
+ (Class)frameViewClassForStyleMask:(NSWindowStyleMask)arg1
{
  return [DEEditorThemeFrame class];
}

- (instancetype)initWithContentRect:(NSRect)contentRect
                          styleMask:(NSWindowStyleMask)style
                            backing:(NSBackingStoreType)bufferingType
                              defer:(BOOL)flag
{
  self = [super initWithContentRect:contentRect styleMask:style backing:bufferingType defer:flag];

  self.titleVisibility = NSWindowTitleVisible;
  self.tabbingMode = NSWindowTabbingModeDisallowed;

  // On Tahoe, we do some swizzling to force the title bar to have a proper background.
  if (@available(macOS 26.0, *)) {
    Class toSwizzle = NSClassFromString(@"NSTitlebarBackgroundView");
    if (toSwizzle) {
      // Make sure we only swizzle once for the duration of our process
      static dispatch_once_t onceToken;
      dispatch_once(&onceToken, ^{
        Method oldMakeClear = class_getInstanceMethod(toSwizzle, @selector(_configureAsEmpty));
        method_setImplementation(oldMakeClear, (IMP)makeClear);
      });
    }
  }

  return self;
}

- (id)_gestureRecognizersStartingWithView:(id)arg1 onEvent:(id)arg2 requireAcceptsFirstMouse:(BOOL)arg3
{
  if (self.attachedSheet) {
    // Default to standard macOS behavior if we have a sheet presented to avoid allowing gestures 'through' the sheet
    return [super _gestureRecognizersStartingWithView:arg1 onEvent:arg2 requireAcceptsFirstMouse:arg3];
  }
  // NSGestureRecognizer also has a -acceptsFirstMouse method but it's private so instead of making sure every
  // gesture recognizer supports it we can just do some magic on NSWindow to allow all of them to support this.
  return [super _gestureRecognizersStartingWithView:arg1 onEvent:arg2 requireAcceptsFirstMouse:NO];
}

- (void)close
{
  [super close];
  _editorWindowChildren = nil;
}

@end
