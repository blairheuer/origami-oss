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

#import "DEDebugGesturesCommand.h"

#import <objc/message.h>
#import <objc/runtime.h>

#import <AppKit/AppKit.h>
#import <DEReportObjC/DEReportObjC.h>
#import <EditorUI/DEEditorViewController.h>

#pragma mark - Output Events

NS_INLINE NSString *_StringFromGRState(NSGestureRecognizerState state)
{
  switch (state) {
    case NSGestureRecognizerStatePossible:
      return @"Possible";
    case NSGestureRecognizerStateBegan:
      return @"Began";
    case NSGestureRecognizerStateChanged:
      return @"Changed";
    case NSGestureRecognizerStateEnded:
      return @"Ended";
    case NSGestureRecognizerStateCancelled:
      return @"Cancelled";
    case NSGestureRecognizerStateFailed:
      return @"Failed";
    default:
      return @"Unknown";
  }
}

@protocol DEDebugGesturesOutput <NSObject>
- (void)logWithOutput:(id<DDebugConsoleOutput>)output;
@end

@interface DEDebugGestureChangeStateOutput : NSObject <DEDebugGesturesOutput>
@property (nonatomic, strong) NSGestureRecognizer *gr;
@property (nonatomic, assign) NSGestureRecognizerState state;
@end

@implementation DEDebugGestureChangeStateOutput
- (void)logWithOutput:(id<DDebugConsoleOutput>)output
{
  // TODO(Stack): It would be nice to have multicolored lines in the console so different states can be colored accordingly
  [output writeCommand:@"%@ (%p) transitioned to -> %@", NSStringFromClass(_gr.class), _gr, _StringFromGRState(_state)];
}

@end

#pragma mark - DEDebugGesturesCommand

// We keep track of this globally for swizzle reasons
typedef void (*OldGestureImplType)(id, SEL, NSGestureRecognizerState);
static IMP _oldGestureImpl;

@interface DEDebugGesturesCommand ()
@property (class, nonatomic, readonly, strong)
  NSMapTable<NSWindow *, DEDebugGesturesCommand *> *attachedDebugCommandByGestureWindow;
@end

@implementation DEDebugGesturesCommand {
  NSMutableSet<NSString *> *_classNamesToShow;
  NSMutableArray<id<DEDebugGesturesOutput>> *_pendingOutput;
  BOOL _includeSystem;
}

+ (NSMapTable<NSWindow *, DEDebugGesturesCommand *> *)attachedDebugCommandByGestureWindow
{
  static NSMapTable<NSWindow *, DEDebugGesturesCommand *> *staticMap = nil;
  static dispatch_once_t onceToken;
  dispatch_once(&onceToken, ^{
    staticMap = [NSMapTable weakToWeakObjectsMapTable];
  });
  return staticMap;
}

+ (DDebugCommandDefinition *)commandDefinition
{
  DDebugCommandDefinition *definition =
    [DDebugCommandDefinition definitionWithInvocationCommand:@"monitor-gestures"
                                                        type:DDebugCommandTypeDocument
                                                 description:@"Logs information about gestures"];
  [definition
    addArgumentWithType:DDebugArgumentTypeString
                   name:@"class"
              shortName:@"c"
               optional:YES
            description:
              @"Provide a gesture class name to focus on. Use comma to provide multiple (e.g. MyGestureClass,SomeOtherGestureClass)"];
  [definition
    addArgumentWithType:DDebugArgumentTypeNumber
                   name:@"includeSystem"
              shortName:@"s"
               optional:YES
            description:
              @"This defaults to NO and will filter out any NS* gestures by default. Pass 1 here to include system gestures as well."];
  return definition;
}

static void _swizzledUpdateState(NSGestureRecognizer *self, SEL _cmd, NSGestureRecognizerState stateValue)
{
  NSWindow *const gestureWindow = self.view.window;
  DEDebugGesturesCommand *const debugCommandInstance =
    [[DEDebugGesturesCommand attachedDebugCommandByGestureWindow] objectForKey:gestureWindow];
  if (debugCommandInstance) {
    // Forward info to log from our command
    [debugCommandInstance pushGestureChange:self state:stateValue];
  } else {
    DECReportWarning(@"%@: Failed to find a valid debug command for this gesture",
                     NSStringFromClass(DEDebugGesturesCommand.class));
  }
  // ALWAYS call original implementation or this will break everything
  auto superMethod = (OldGestureImplType)_oldGestureImpl;
  superMethod(self, _cmd, stateValue);
}

- (void)pushGestureChange:(NSGestureRecognizer *)gesture state:(NSGestureRecognizerState)state
{
  if ([self filterGesture:gesture]) {
    // This should already be main queue since we're hooking into UI events
    DEDebugGestureChangeStateOutput *const output = [DEDebugGestureChangeStateOutput new];
    output.gr = gesture;
    output.state = state;
    [_pendingOutput addObject:output];
  }
}

- (BOOL)filterGesture:(NSGestureRecognizer *)gesture
{
  if ([gesture.className hasPrefix:@"NS"]) {
    if (!_includeSystem) {
      return NO;
    }
  }
  if (_classNamesToShow.count > 0) {
    if (![_classNamesToShow containsObject:gesture.className]) {
      return NO;
    }
  }
  return YES;
}

- (DDebugCommandAction)runWithContext:(id<DDebugExecutionContext>)context output:(id<DDebugConsoleOutput>)output
{
  DEEditorViewController *const viewController = self.editorViewController;
  NSWindow *editorWindow = viewController.view.window;
  [[self.class attachedDebugCommandByGestureWindow] setObject:self forKey:editorWindow];

  // Read input and setup initial state
  _pendingOutput = [NSMutableArray new];
  _classNamesToShow = [NSMutableSet new];
  if ([context hasValueForArgument:@"class"]) {
    NSString *const classes = [context readArgument:@"class"];
    NSArray<NSString *> *const classesByComma = [classes componentsSeparatedByString:@","];
    for (NSString *const clazz in classesByComma) {
      [_classNamesToShow
        addObject:[clazz stringByTrimmingCharactersInSet:NSCharacterSet.whitespaceAndNewlineCharacterSet]];
    }
  }
  _includeSystem =
    [context hasValueForArgument:@"includeSystem"] && [context readArgumentAsNumber:@"includeSystem"] > 0;
  // Set up gesture swizzling
  [output writeSuccess:@"Gesture swizzling"];
  Class toSwizzle = [NSGestureRecognizer class];
  Method oldMethod = class_getInstanceMethod(toSwizzle, @selector(setState:));
  _oldGestureImpl = method_setImplementation(oldMethod, (IMP)_swizzledUpdateState);
  return DDebugCommandActionContinue;
}

- (DDebugCommandAction)tickWithContext:(id<DDebugExecutionContext>)context output:(id<DDebugConsoleOutput>)output
{
  if (_pendingOutput.count > 0) {
    for (id<DEDebugGesturesOutput> toOutput in _pendingOutput) {
      [toOutput logWithOutput:output];
    }
    [_pendingOutput removeAllObjects];
  }
  return DDebugCommandActionContinue;
}

- (void)terminateWithReason:(DDebugCommandTerminateReason)reason
                    context:(id<DDebugExecutionContext>)context
                     output:(id<DDebugConsoleOutput>)output
{
  [output writeSuccess:@"Removing gesture swizzling"];
  // Clean up swizzling
  Class toSwizzle = [NSGestureRecognizer class];
  Method currentMethod = class_getInstanceMethod(toSwizzle, @selector(setState:));
  method_setImplementation(currentMethod, _oldGestureImpl);
  _oldGestureImpl = nil;

  // Remove this instance from our map
  DEEditorViewController *const viewController = self.editorViewController;
  NSWindow *editorWindow = viewController.view.window;
  [[self.class attachedDebugCommandByGestureWindow] removeObjectForKey:editorWindow];
}

@end
