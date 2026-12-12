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

#import "DEDebugSampleCommands.h"

#import <DEReportObjC/DEReportObjC.h>

#pragma mark - DDebugSampleRunLoopCommand

@implementation DEDebugSampleRunLoopCommand {
  NSUInteger _tickCount;
  NSUInteger _tick;
}

+ (DDebugCommandDefinition *)commandDefinition
{
  DDebugCommandDefinition *definition =
    [DDebugCommandDefinition definitionWithInvocationCommand:@"count"
                                                        type:DDebugCommandTypeGlobal
                                                 description:@"Counts to a number. Sample of a run loop based command"];
  [definition addArgumentWithType:DDebugArgumentTypeNumber
                             name:@"max"
                        shortName:@"m"
                         optional:YES
                      description:@"Specify the number to count towards!"];
  return definition;
}

- (DDebugCommandAction)runWithContext:(id<DDebugExecutionContext>)context output:(id<DDebugConsoleOutput>)output
{
  [output writeInfo:@"Running"];
  _tickCount = 100;
  if ([context hasValueForArgument:@"max"]) {
    _tickCount = (NSUInteger)[context readArgumentAsNumber:@"max"];
  }
  _tick = 0;
  return DDebugCommandActionContinue;
}

- (DDebugCommandAction)tickWithContext:(id<DDebugExecutionContext>)context output:(id<DDebugConsoleOutput>)output
{
  _tick++;
  if (_tick >= _tickCount) {
    return DDebugCommandActionTerminate;
  }

  [output clearScreen];
  [output writeWarning:@"Tick: %lu", _tick + 1];
  return DDebugCommandActionContinue;
}

- (void)terminateWithReason:(DDebugCommandTerminateReason)reason
                    context:(id<DDebugExecutionContext>)context
                     output:(id<DDebugConsoleOutput>)output
{
  [output writeSuccess:@"Done!"];
}

@end

#pragma mark - DDebugSampleScreensaverCommand

static const CGFloat kScreensaverBlockSize = 50;

@interface DEDebugSampleScreensaverView : NSView
@property (nonatomic, assign) CGPoint position;
@property (nonatomic, copy) NSColor *color;
+ (instancetype)new NS_UNAVAILABLE;
- (instancetype)init NS_UNAVAILABLE;
@end

@implementation DEDebugSampleScreensaverView

- (void)setPosition:(CGPoint)position
{
  _position = position;
  [self setNeedsDisplay:YES];
}

- (void)setColor:(NSColor *)color
{
  _color = [color copy];
  [self setNeedsDisplay:YES];
}

- (void)drawRect:(NSRect)dirtyRect
{
  [[NSColor blackColor] setFill];
  NSRectFill(self.bounds);

  [self.color setFill];
  NSRectFill({self.position, {kScreensaverBlockSize, kScreensaverBlockSize}});
}

@end

@implementation DEDebugSampleScreensaverCommand {
  CGPoint _velocity;
  DEDebugSampleScreensaverView *_view;
}

NS_INLINE NSColor *randomColor()
{
  return [NSColor colorWithHue:arc4random_uniform(256) / 255.0 saturation:0.8 brightness:0.7 alpha:1];
}

+ (DDebugCommandDefinition *)commandDefinition
{
  return [DDebugCommandDefinition definitionWithInvocationCommand:@"screensaver"
                                                             type:DDebugCommandTypeGlobal
                                                      description:@"Illustrates custom output"];
}

- (void)prepareCustomOutputViewWithContext:(id<DDebugExecutionContext>)context
{
  _view = [[DEDebugSampleScreensaverView alloc] initWithFrame:CGRectZero];
}

- (DDebugCommandAction)runWithContext:(id<DDebugExecutionContext>)context output:(id<DDebugConsoleOutput>)output
{
  _view.position = CGPointZero;
  _view.color = randomColor();
  _velocity = CGPointMake(0.8, 1);
  return DDebugCommandActionContinue;
}

- (NSView *)customOutputView
{
  return _view;
}

- (DDebugCommandAction)tickWithContext:(id<DDebugExecutionContext>)context output:(id<DDebugConsoleOutput>)output
{
  CGFloat x = _view.position.x + _velocity.x * 2;
  CGFloat y = _view.position.y + _velocity.y * 2;
  if (x > _view.bounds.size.width - kScreensaverBlockSize) {
    _velocity.x = -1;
    _view.color = randomColor();
  } else if (x < 0) {
    _velocity.x = 1;
    _view.color = randomColor();
  }
  if (y > _view.bounds.size.height - kScreensaverBlockSize) {
    _velocity.y = -1;
    _view.color = randomColor();
  } else if (y < 0) {
    _velocity.y = 1;
    _view.color = randomColor();
  }
  _view.position = {x, y};
  return DDebugCommandActionContinue;
}

@end

#pragma mark - DDebugSampleCanvasHitTest

@implementation DEDebugSampleCanvasHitTest {
  id _lastResults;
}

+ (DDebugCommandDefinition *)commandDefinition
{
  return [DDebugCommandDefinition definitionWithInvocationCommand:@"hittest"
                                                             type:DDebugCommandTypeDocument
                                                      description:@"Logs anytime canvas selection does a hit test"];
}

- (DDebugCommandAction)runWithContext:(id<DDebugExecutionContext>)context output:(id<DDebugConsoleOutput>)output
{
  return DDebugCommandActionContinue;
}

- (void)hitTest:(id)sender context:(id)context
{
  _lastResults = context;
}

- (DDebugCommandAction)tickWithContext:(id<DDebugExecutionContext>)context output:(id<DDebugConsoleOutput>)output
{
  if (_lastResults) {
    [output writeInfo:@"Hit test:"];
    [output writeCommand:@"%@", _lastResults];
    _lastResults = nil;
  }

  return DDebugCommandActionContinue;
}

@end

#pragma mark - DEDebugSampleReadInputCommand

@implementation DEDebugSampleReadInputCommand

+ (DDebugCommandDefinition *)commandDefinition
{
  return [DDebugCommandDefinition
    definitionWithInvocationCommand:@"echo"
                               type:DDebugCommandTypeGlobal
                        description:@"Asks for input and prints it back out. Simple demo of text input"];
}

- (DDebugCommandAction)runWithContext:(id<DDebugExecutionContext>)context output:(id<DDebugConsoleOutput>)output
{
  [output clearScreen];
  return DDebugCommandActionContinue;
}

- (DDebugCommandAction)tickWithContext:(id<DDebugExecutionContext>)context output:(id<DDebugConsoleOutput>)output
{
  [output writeInfo:@"Hi! Enter something for me to echo back!"];
  // Request text input
  return DDebugCommandActionWaitForTextInput;
}

- (DDebugCommandAction)readInput:(NSString *)input
                         context:(id<DDebugExecutionContext>)context
                          output:(id<DDebugConsoleOutput>)output
{
  [output writeInfo:@"You typed: %@", input];
  [output writeSuccess:@"C ya!"];
  return DDebugCommandActionTerminate;
}

@end

#pragma mark - DEDebugSampleGuessTheNumberGame

typedef NS_ENUM(NSUInteger, DEDebugSampleGuessGameState) {
  DEDebugSampleGuessGameStateIntro,
  DEDebugSampleGuessGameStateGuessing,
};

/**
 Simple game but outlines a good structure for having longer running async applications
 that support text input
 */
@implementation DEDebugSampleGuessTheNumberGame {
  NSUInteger _maxNumber;
  NSUInteger _correctNumber;
  NSUInteger _lastGuess;
  NSUInteger _numberOfGuesses;
  BOOL _badInput;
  DEDebugSampleGuessGameState _gameState;
}

+ (DDebugCommandDefinition *)commandDefinition
{
  DDebugCommandDefinition *const definition =
    [DDebugCommandDefinition definitionWithInvocationCommand:@"number-guess"
                                                        type:DDebugCommandTypeGlobal
                                                 description:@"Let's you guess the number!"];
  [definition addArgumentWithType:DDebugArgumentTypeNumber
                             name:@"maximum"
                        shortName:@"m"
                         optional:YES
                      description:@"The maximum number to guess. Defaults to 100"];
  return definition;
}

- (DDebugCommandAction)runWithContext:(id<DDebugExecutionContext>)context output:(id<DDebugConsoleOutput>)output
{
  // Setup state here. We won't start the game loop until -tickWithContext:
  _gameState = DEDebugSampleGuessGameStateIntro;
  return DDebugCommandActionContinue;
}

- (DDebugCommandAction)tickWithContext:(id<DDebugExecutionContext>)context output:(id<DDebugConsoleOutput>)output
{
  if (_gameState == DEDebugSampleGuessGameStateIntro) {
    [output clearScreen];
    if ([context hasValueForArgument:@"maximum"]) {
      _maxNumber = (NSUInteger)[context readArgumentAsNumber:@"maximum"];
    } else {
      _maxNumber = 100;
    }
    _correctNumber = (NSUInteger)1 + arc4random() % (_maxNumber - 2);
    [output writeInfo:@"I'm thinking of a number between 1 and %lu", (unsigned long)_maxNumber];
    [output writeSuccess:@"Good Luck!"];
    _gameState = DEDebugSampleGuessGameStateGuessing;
    return DDebugCommandActionWaitForTextInput;
  } else if (_gameState == DEDebugSampleGuessGameStateGuessing) {
    // Just skip straight to another guess
    if (_badInput) {
      return DDebugCommandActionWaitForTextInput;
    }
    // We should have the last result read to _lastGuess
    [output writeWarning:@"You guessed: %lu", (unsigned long)_lastGuess];
    if (_lastGuess == _correctNumber) {
      [output writeSuccess:@"That's correct!! :)"];
      return DDebugCommandActionTerminate;
    } else {
      if (_lastGuess < _correctNumber) {
        [output writeInfo:@"Too low!"];
      } else {
        [output writeError:@"Too High!"];
      }
      return DDebugCommandActionWaitForTextInput;
    }
  } else {
    // Game has ended
    [output writeSuccess:@"Thanks for playing!"];
  }
  return DDebugCommandActionTerminate;
}

- (DDebugCommandAction)readInput:(NSString *)input
                         context:(id<DDebugExecutionContext>)context
                          output:(id<DDebugConsoleOutput>)output
{
  // See if we can parse into a number
  static NSNumberFormatter *formatter = nil;
  static dispatch_once_t onceToken;
  dispatch_once(&onceToken, ^{
    formatter = [NSNumberFormatter new];
    formatter.allowsFloats = NO;
  });
  NSNumber *parsed = [formatter numberFromString:input];
  _numberOfGuesses++;
  if (parsed != nil) {
    _badInput = NO;
    _lastGuess = parsed.integerValue;
  } else {
    _badInput = YES;
    [output writeError:@"I'm not sure how to respond to that number..."];
  }
  // Continue here so we'll get a -tick event before asking for more input
  return DDebugCommandActionContinue;
}

@end

#pragma mark - DEDebugSampleMenus

typedef NS_ENUM(NSUInteger, DEDebugSampleMenusState) {
  DEDebugSampleMenusStateRootMenu,
  DEDebugSampleMenusStateSubMenu,
  DEDebugSampleMenusStateTerminated,
};

/**
 Shows how to use the menu helper
 */
@implementation DEDebugSampleMenus {
  DDebugCommandMenu *_rootMenu;
  DDebugCommandMenu *_subMenu;
  DEDebugSampleMenusState _state;
}

+ (DDebugCommandDefinition *)commandDefinition
{
  return [DDebugCommandDefinition definitionWithInvocationCommand:@"menus"
                                                             type:DDebugCommandTypeGlobal
                                                      description:@"Shows off text based menus"];
}

#pragma mark - Menu Handlers

- (void)_showSubmenu:(DDebugCommandMenuItem *)item output:(id<DDebugConsoleOutput>)output
{
  _state = DEDebugSampleMenusStateSubMenu;
}

- (void)_printMessage:(DDebugCommandMenuItem *)item output:(id<DDebugConsoleOutput>)output
{
  [output writeSuccess:@"Hello World! I've been printed from a menu handler"];
}

- (void)_printWarning:(DDebugCommandMenuItem *)item output:(id<DDebugConsoleOutput>)output
{
  [output writeWarning:@"I'm a warning, printed from a submenu"];
}

- (void)_terminate
{
  _state = DEDebugSampleMenusStateTerminated;
}

- (void)_goBack
{
  _state = DEDebugSampleMenusStateRootMenu;
}

- (DDebugCommandAction)runWithContext:(id<DDebugExecutionContext>)context output:(id<DDebugConsoleOutput>)output
{
  // Setup our menus now and keep them around
  _rootMenu = [DDebugCommandMenu new];
  [_rootMenu addMenuItem:[DDebugCommandMenuItem menuItemWithLabel:@"Show Submenu"
                                                           target:self
                                                           action:@selector(_showSubmenu:output:)]];
  [_rootMenu addMenuItem:[DDebugCommandMenuItem menuItemWithLabel:@"Say Hello"
                                                           target:self
                                                           action:@selector(_printMessage:output:)]];
  [_rootMenu addMenuItem:[DDebugCommandMenuItem menuItemWithLabel:@"Exit" target:self action:@selector(_terminate)]];

  _subMenu = [DDebugCommandMenu new];
  [_subMenu addMenuItem:[DDebugCommandMenuItem menuItemWithLabel:@"Show a Warning"
                                                          target:self
                                                          action:@selector(_printWarning:output:)]];
  [_subMenu addMenuItem:[DDebugCommandMenuItem menuItemWithLabel:@"< Back" target:self action:@selector(_goBack)]];

  _state = DEDebugSampleMenusStateRootMenu;
  return DDebugCommandActionContinue;
}

- (DDebugCommandAction)tickWithContext:(id<DDebugExecutionContext>)context output:(id<DDebugConsoleOutput>)output
{
  switch (_state) {
    case DEDebugSampleMenusStateRootMenu:
      [_rootMenu showMenuWithOutput:output];
      return DDebugCommandActionWaitForTextInput;
    case DEDebugSampleMenusStateSubMenu:
      [_subMenu showMenuWithOutput:output];
      return DDebugCommandActionWaitForTextInput;
    case DEDebugSampleMenusStateTerminated:
      return DDebugCommandActionTerminate;
    default:
      DE_SWITCH_UNEXPECTED_VALUE_REPORT_AND_ABORT(DEDebugSampleMenusState, _state);
  }
}

- (DDebugCommandAction)readInput:(NSString *)input
                         context:(id<DDebugExecutionContext>)context
                          output:(id<DDebugConsoleOutput>)output
{
  if (_state == DEDebugSampleMenusStateRootMenu) {
    if (![_rootMenu handleMenuWithInput:input output:output]) {
      return DDebugCommandActionWaitForTextInput;
    }
  } else if (_state == DEDebugSampleMenusStateSubMenu) {
    if (![_subMenu handleMenuWithInput:input output:output]) {
      return DDebugCommandActionWaitForTextInput;
    }
  }
  return DDebugCommandActionContinue;
}

@end
