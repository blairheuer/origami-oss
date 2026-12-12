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

#import "DEDebugConsoleViewController.h"

#import <DEReportObjC/DEReportObjC.h>
#import <DEView/DEView.h>
#import <DebugCore/DDebugMetaExecutionContext.h>
#import <DebugCore/DebugCore.h>
#import <EditorLib/DEDocument.h>
#import <Model/NSNumber+DEIdentifier.h>
#import <Utils/DDefines.h>
#import <Utils/DESafeAccess.h>
#import <Utils/NSEvent+DAdditions.h>
#import <Utils/NSTimer+DEWeakTarget.h>
#import <ViewUtils/DETabBarViewController.h>
#import <ViewerEditorLib/DEViewerController.h>

#import "DEDebugConsoleCommandController.h"
#import "DEDebugConsoleOutputController.h"
#import "DEDebugConsoleTextView.h"
#import "DEEditorDebugCommand.h"
#import "DEEditorViewController.h"
#import "DERendererDebugCommand.h"
#import "NSColor+DebugConsole.h"

@class DEPlainTextView;

@protocol DEPlainTextViewOperationsDelegate <NSObject>
- (void)plainTextViewDidClearScreen:(DEPlainTextView *)plainTextView;
- (void)plainTextViewDidCancelCommand:(DEPlainTextView *)plainTextView;
@end

// Just prevents pasting attributes
@interface DEPlainTextView : NSTextView

D_INIT_AND_NEW_UNAVAILABLE

- (nonnull instancetype)initWithFrame:(NSRect)frameRect
                        textContainer:(nullable NSTextContainer *)container NS_DESIGNATED_INITIALIZER;
- (nullable instancetype)initWithCoder:(NSCoder *)coder NS_DESIGNATED_INITIALIZER;

@property (nonatomic, weak) id<DEPlainTextViewOperationsDelegate> operationsDelegate;
@end

@implementation DEPlainTextView

- (instancetype)initWithFrame:(NSRect)frameRect textContainer:(NSTextContainer *)container
{
  return [super initWithFrame:frameRect textContainer:container];
}

- (instancetype)initWithCoder:(NSCoder *)coder
{
  return [super initWithCoder:coder];
}

- (void)paste:(id)sender
{
  [self pasteAsPlainText:sender];
}

- (void)keyDown:(NSEvent *)event
{
  [super keyDown:event];

  if (event.commandIsDown && event.keyCode == 0x28 /* CMD + K */) {
    // clear
    [self.operationsDelegate plainTextViewDidClearScreen:self];
  } else if (event.controlIsDown && event.keyCode == 0x08 /* CTRL + C */) {
    // terminate
    [self.operationsDelegate plainTextViewDidCancelCommand:self];
  }
}

@end

@interface DDebugConsoleViewController () <NSSplitViewDelegate,
                                           DEDebugConsoleTextViewCommandDelegate,
                                           DDebugExecutionContext,
                                           DDebugMetaExecutionContext,
                                           DEPlainTextViewOperationsDelegate>

@end

@implementation DDebugConsoleViewController {
  DEDebugConsoleTextView *_consoleView;
  NSScrollView *_lastScrollView;
  // Global contexts are limited to certain commands that don't need document state
  BOOL _isGlobalContext;

  DDebugConsoleCommandController *_commandController;

  __weak DEEditorViewController *_editorController;
  __weak DEViewerController *_viewerController;

  // Execution info
  NSString *_argsString;
  NSDictionary<NSString *, id> *_currentParsedArgs;
  DDebugCommandDefinition *_currentDefinition;
  DDebugCommand *_currentCommand;

  // Tick timer for continuous operations
  NSTimer *_continuousOperationTickTimer;
  BOOL _waitingForUserInput;
  BOOL _waitingForKeyInput;
  BOOL _processingKeyInput;

  __weak id<DEBottomHUDSurfaceAPI> _hudAPI;
  NSButton *_stopExecutionButton;
  NSString *_lastCommandName;
}

- (instancetype)initAsGlobalContext
{
  if (!(self = [super initWithNibName:nil bundle:nil])) {
    return nil;
  }

  _isGlobalContext = YES;

  return self;
}

- (instancetype)initWithDocument:(DEDocument *)document
                editorController:(DEEditorViewController *)editorController
                viewerController:(DEViewerController *)viewerController
{
  if (!(self = [super initWithNibName:nil bundle:nil])) {
    return nil;
  }

  _document = document;
  _editorController = editorController;
  _viewerController = viewerController;

  return self;
}

- (void)loadView
{
  self.view = [[DEView alloc] initWithFrame:CGRectZero];
  self.view.autoresizingMask = NSViewWidthSizable | NSViewHeightSizable;
}

- (void)viewDidLoad
{
  [super viewDidLoad];
  _consoleView = [[DEDebugConsoleTextView alloc] initWithFrame:self.view.bounds commandDelegate:self];
  _consoleView.autoresizingMask = NSViewWidthSizable | NSViewHeightSizable;
  [self.view addSubview:wrapInScrollView(_consoleView)];

  _commandController = [DDebugConsoleCommandController new];
  [_commandController loadAllCommands];
  NSUInteger commandCount =
    _isGlobalContext ? _commandController.globalCommandCount : _commandController.documentCommandCount;

  static NSArray<NSColor *> *gradientColors = nil;
  static dispatch_once_t onceToken;
  dispatch_once(&onceToken, ^{
    gradientColors = @[
      [NSColor colorWithCalibratedRed:1.00 green:0.42 blue:0.15 alpha:1.0], // Neon orange
      [NSColor colorWithCalibratedRed:0.98 green:0.27 blue:0.55 alpha:1.0], // Hot pink
      [NSColor colorWithCalibratedRed:0.60 green:0.18 blue:0.80 alpha:1.0], // Electric purple
      [NSColor colorWithCalibratedRed:0.20 green:0.60 blue:0.90 alpha:1.0], // Vivid blue
      [NSColor colorWithCalibratedRed:0.40 green:0.80 blue:1.00 alpha:1.0] // Bright sky blue
    ];
  });

  // Write a welcome message
  BOOL plural = commandCount > 1;
  // Only show this for inline consoles
  if (_hudAPI) {
    [_consoleView.outputController writeLine:@"████  ████  █  ████  ████  █▀█ █▀█  █" withColor:gradientColors[0]];
    [_consoleView.outputController writeLine:@"█  █  █  █  █  █     █  █  █▀█ █▀█  █" withColor:gradientColors[1]];
    [_consoleView.outputController writeLine:@"█  █  ██ █  █  █ █   ████  █ ███ █  █" withColor:gradientColors[2]];
    [_consoleView.outputController writeLine:@"█  █  █ █   █  █  █  █  █  █  █  █  █" withColor:gradientColors[3]];
    [_consoleView.outputController writeLine:@"████  █  █  █  ████  █  █  █     █  █" withColor:gradientColors[4]];
  }
  [_consoleView.outputController
    writeInfo:@"Origami Debug Console. There %@ %lu command%@ available. Type 'help' to see them",
              plural ? @"are" : @"is",
              commandCount,
              plural ? @"s" : @""];
  if (_isGlobalContext) {
    [_consoleView.outputController
      writeLine:
        @"This is the global debug console. The commands listed here can be run without any context from a document. If a document is open then another tab will appear and provide a debug console specifically for that document, allowing for more commands to be executed"];
  } else {
    [_consoleView.outputController
      writeLine:
        @"This is a debug console specifically for this file. Some commands will display information from this document"];
  }
  [_consoleView.outputController readyForInput];
}

- (void)viewDidAppear
{
  [super viewDidAppear];
  if (!_currentCommand) {
    [self.view.window makeFirstResponder:_consoleView];
  }

  // At this stage we should be presented in the tab bar controller so make sure we set content insets as our tab style is translucent
  _consoleView.textContainerInset = CGSizeMake(4, self.tabBarViewController.tabBarTopInset + 8);
}

- (BOOL)textEntryEnabled
{
  return _consoleView.editable;
}

- (void)setTextEntryEnabled:(BOOL)enable
{
  _consoleView.editable = enable;
  _consoleView.selectable = enable;
  if (enable) {
    [_consoleView.outputController readyForInput];
  }
}

- (void)mountCustomOutputViewIfRequired:(DDebugCommand *)command
{
  if (command.customOutputView) {
    NSView *v = command.customOutputView;
    [self.view addSubview:v];
    const CGFloat topInset = self.tabBarViewController.tabBarTopInset;
    v.frame = CGRectMake(0, topInset, self.view.bounds.size.width, self.view.bounds.size.height - topInset);
    v.autoresizingMask = NSViewWidthSizable | NSViewHeightSizable;
    _lastScrollView = _consoleView.enclosingScrollView;
    [_lastScrollView removeFromSuperview];
  }
}

- (void)unmountCustomOutputViewIfRequired:(DDebugCommand *)command
{
  if (command.customOutputView) {
    [command.customOutputView removeFromSuperview];
    [self.view addSubview:_lastScrollView];
  }
}

- (void)dealloc
{
  [self terminateCurrentCommand];
}

#pragma mark - Helpers

NS_INLINE NSScrollView *wrapInScrollView(NSView *view)
{
  NSScrollView *scrollView = [[NSScrollView alloc] initWithFrame:CGRectZero];
  scrollView.autoresizingMask = NSViewWidthSizable | NSViewHeightSizable;
  scrollView.documentView = view;
  scrollView.hasVerticalScroller = YES;
  scrollView.hasHorizontalScroller = NO;
  return scrollView;
}

#pragma mark - NSSplitViewDelegate

- (CGFloat)splitView:(NSSplitView *)splitView
  constrainSplitPosition:(CGFloat)proposedPosition
             ofSubviewAt:(NSInteger)dividerIndex
{
  CGFloat min = 100;
  CGFloat max = splitView.bounds.size.height - min;

  // Clamp to avoid collapsing the console entirely
  return MIN(MAX(min, proposedPosition), max);
}

#pragma mark - DEDebugConsoleTextViewCommandDelegate

- (void)debugConsoleTextViewTerminateActiveCommand:(DEDebugConsoleTextView *)textView
{
  [self terminateCurrentCommand];
}

- (void)debugConsoleTextView:(DEDebugConsoleTextView *)textView shouldRunCommand:(NSString *)commandBuffer
{
  // Make sure we reset any state we may have had from the last run
  _lastCommandName = nil;
  _currentParsedArgs = nil;
  _argsString = nil;
  _currentDefinition = nil;

  // Get the command that was just invoked and see if we have provided enough information to run a command
  DDebugConsoleOutputController *const output = _consoleView.outputController;
  [output writeCommand:@"%@", commandBuffer];
  NSCharacterSet *const newLines = NSCharacterSet.newlineCharacterSet;
  NSCharacterSet *const whitespace = NSCharacterSet.whitespaceCharacterSet;
  NSString *const commandAndArgs = [commandBuffer stringByTrimmingCharactersInSet:newLines];

  // Simple way to see if we've provided arguments
  NSRange rangeOfFirstSpace = [commandAndArgs rangeOfString:@" "];
  const BOOL hasArgs = rangeOfFirstSpace.location != NSNotFound;
  const DDebugCommandType type = _isGlobalContext ? DDebugCommandTypeGlobal : DDebugCommandTypeDocument;

  // Strip the actual command out
  NSString *const command = hasArgs ? [commandAndArgs substringToIndex:rangeOfFirstSpace.location] : commandAndArgs;
  _argsString = hasArgs
    ? [[commandAndArgs substringFromIndex:rangeOfFirstSpace.location] stringByTrimmingCharactersInSet:newLines]
    : nil;
  // We create a version with no whitespace that we can use to check for things like the command name passed to 'help'
  NSString *const singleArgumentArgsString = [_argsString stringByTrimmingCharactersInSet:whitespace];

  // Special case for the help command
  if ([command isEqualToString:@"help"]) {
    if (singleArgumentArgsString.length > 0) {
      // Maybe find info about a specific command
      const Class commandClass = [_commandController debugCommandForString:singleArgumentArgsString type:type];
      if (!commandClass) {
        [output writeError:@"No command named %@", singleArgumentArgsString];
        [self setTextEntryEnabled:YES];
        return;
      }
      _currentDefinition = [commandClass commandDefinition];
      [self _writeCommandDefinition:_currentDefinition output:output];
      [self setTextEntryEnabled:YES];
      return;
    } else {
      NSArray<NSString *> *const commandNames = [_commandController availableCommandActionsForType:type];
      for (NSString *commandName : commandNames) {
        [output writeWarning:@"%@", commandName];
      }
      [output writeInfo:@"Type 'help COMMAND' to see help info for a specific command"];
      [self setTextEntryEnabled:YES];
    }
    return;
  }

  // Find the definition for this command
  const Class commandClass = [_commandController debugCommandForString:command type:type];
  if (!commandClass) {
    [output writeError:@"'%@' is not a valid command. type 'help' to see all available commands", command];
    [self setTextEntryEnabled:YES];
    return;
  }

  _currentDefinition = [commandClass commandDefinition];

  // Do we need to validate arguments?
  NSArray<DDebugArgumentInfo *> *arguments = _currentDefinition.allArguments;
  if (arguments.count > 0 && _argsString != nil) {
    // Make sure this command is valid and parse the args
    NSError *error = nil;
    // Parse the original string here with whitespace so we can support multiple arguments
    _currentParsedArgs = [_commandController parseCommandArguments:_argsString
                                                        definition:_currentDefinition
                                                             error:&error];
    if (!_currentParsedArgs) {
      [output writeError:@"%@", error.localizedDescription];
      [self setTextEntryEnabled:YES];
      return;
    }
  }

  // Main execution entry point
  _lastCommandName = command;
  _currentCommand = [[commandClass alloc] init];

  // If this is an editor based command we need to set some properties
  if ([_currentCommand conformsToProtocol:@protocol(DEEditorDebugCommandInfo)]) {
    [(id<DEEditorDebugCommandInfo>)_currentCommand configureWithEditorViewController:_editorController
                                                                     modelController:_editorController.modelController];
  } else if ([_currentCommand conformsToProtocol:@protocol(DERendererDebugCommandInfo)]) {
    [(id<DERendererDebugCommandInfo>)_currentCommand configureWithEditorViewController:_editorController
                                                                      viewerController:_viewerController];
  }

  // Give the command a chance to prepare the view
  [_currentCommand prepareCustomOutputViewWithContext:self];
  // Mount custom output if needed after the initial run method
  [self mountCustomOutputViewIfRequired:_currentCommand];

  // Run the command
  [output resetIndent];
  [output writeNewLine];
  [self setTextEntryEnabled:NO];
  _consoleView.activeCommand = _currentCommand;
  const DDebugCommandAction action = [_currentCommand runWithContext:self output:_consoleView.outputController];
  [self _processCommandAction:action];

  // Setup our tick timer if this command is still running
  if (action != DDebugCommandActionTerminate) {
    _continuousOperationTickTimer = [NSTimer timerWithTimeInterval:1 / 60.0
                                                        weakTarget:self
                                                          selector:@selector(continuousOperationTicked:)
                                                          userInfo:nil
                                                           repeats:YES];
    // This allows debug operations to run when things like gestures are happening
    [NSRunLoop.mainRunLoop addTimer:_continuousOperationTickTimer forMode:NSRunLoopCommonModes];

    // Now we should add our terminate button since we know we aren't a one off execution
    // otherwise it can flicker the button as it adds it and removes it immediately
    _stopExecutionButton = [NSButton buttonWithTitle:[NSString stringWithFormat:@"Terminate %@", _lastCommandName]
                                              target:self
                                              action:@selector(terminateCurrentCommand)];
    [_hudAPI addTitlebarButtonWithIdentifier:@"stop" button:_stopExecutionButton];
  }
}

- (void)debugConsoleTextView:(DEDebugConsoleTextView *)textView didEnterText:(NSString *)commandBuffer
{
  [_consoleView.outputController writeNewLine];
  DDebugCommandAction action = [_currentCommand readInput:commandBuffer
                                                  context:self
                                                   output:_consoleView.outputController];
  // Set this here first because processing the action could enable it if the command ends
  // and we don't want to overwrite that
  [self setTextEntryEnabled:NO];
  [self _processCommandAction:action];
  // This action may re-enable text input so only reset the flag
  // when the returned action here is not text input.
  // Otherwise, we can have a race condition between this and the -tick timer
  if (action != DDebugCommandActionWaitForTextInput) {
    _waitingForUserInput = NO;
  }
}

#pragma mark - Command Outputs

NS_INLINE NSString *argumentTypeAsString(DDebugArgumentType type)
{
  switch (type) {
    case DDebugArgumentTypeNumber:
      return @"Number";
    case DDebugArgumentTypeString:
      return @"String";
    case DDebugArgumentTypeIdentifier:
      return @"Identifier";

    case DDebugArgumentTypeAny:
    default:
      break;
  };

  // Default response
  return @"Any Type";
}

- (void)_writeCommandDefinition:(DDebugCommandDefinition *)definition output:(id<DDebugConsoleOutput>)output
{
  [output writeInfo:@"%@", definition.command];
  [definition printDescriptionWithOutput:output];

  for (DDebugArgumentInfo *info in definition.allArguments) {
    [output write:[NSString stringWithFormat:@"%@ : %@ [-%@] %@  ",
                                             info.name,
                                             argumentTypeAsString(info.type),
                                             info.shortName,
                                             info.optional ? @"Optional" : @"Required"]
        withColor:[NSColor warningTextColor]];
    [output writeLine:info.argumentDescription withColor:[NSColor commandTextColor]];
  }
}

#pragma mark - DEPlainTextOperationsDelegate

- (void)plainTextViewDidCancelCommand:(DEPlainTextView *)plainTextView
{
}

- (void)plainTextViewDidClearScreen:(DEPlainTextView *)plainTextView
{
  [_consoleView.outputController clearScreen];
}

#pragma mark -

- (void)terminateCurrentCommand
{
  [self _terminateCurrentCommand:YES];
}

- (void)_terminateCurrentCommand:(BOOL)forcefully
{
  [_hudAPI removeTitlebarButtonWithIdentifier:@"stop"];
  // Stop our timer first so we don't call -tickWithContext while terminating
  if (_continuousOperationTickTimer.isValid) {
    [_continuousOperationTickTimer invalidate];
    _continuousOperationTickTimer = nil;
  }

  // Allow the debug command a chance to cleanup and provide final output
  const DDebugCommandTerminateReason reason =
    forcefully ? DDebugCommandTerminateReasonForced : DDebugCommandTerminateReasonCommandInitiated;
  [_currentCommand terminateWithReason:reason context:self output:_consoleView.outputController];

  // Ok, at this point the command is done so we need to cleanup
  if (forcefully) {
    [_consoleView.outputController writeCommand:@"----------- terminated"];
  }

  // Reset state
  _consoleView.activeCommand = nil;
  _waitingForUserInput = NO;
  _waitingForKeyInput = NO;
  _processingKeyInput = NO;
  [self unmountCustomOutputViewIfRequired:_currentCommand];
  [self setTextEntryEnabled:YES];
  _currentCommand = nil;
  [_hudAPI removeTitlebarButtonWithIdentifier:@"stop"];
}

#pragma mark - Run loop

- (void)continuousOperationTicked:(NSTimer *)sender
{
  if (_waitingForUserInput || _processingKeyInput) {
    return;
  }
  DDebugCommandAction action = [_currentCommand tickWithContext:self output:_consoleView.outputController];
  [self _processCommandAction:action];
}

- (void)_processCommandAction:(DDebugCommandAction)action
{
  if (action == DDebugCommandActionTerminate) {
    [self _terminateCurrentCommand:NO];
  } else if (action == DDebugCommandActionWaitForTextInput) {
    DEReportMustFixIf(_currentCommand.customOutputView != nil,
                      @"You can't read text input from a command with a custom UI");
    _waitingForUserInput = YES;
    [self setTextEntryEnabled:YES];
  } else if (action == DDebugCommandActionWaitForKeyInput) {
    // This should already be NO, but just in case
    [self setTextEntryEnabled:NO];
    _waitingForKeyInput = YES;
    [self.view.window makeFirstResponder:self];
  }
}

- (BOOL)becomeFirstResponder
{
  if (_waitingForKeyInput) {
    return YES;
  }
  return [super becomeFirstResponder];
}

- (void)keyDown:(NSEvent *)event
{
  [super keyDown:event];
  if (_waitingForKeyInput) {
    _processingKeyInput = YES;
    _waitingForKeyInput = NO;
    DDebugCommandAction action = [_currentCommand handleKeyInput:event
                                                         context:self
                                                          output:_consoleView.outputController];
    [self _processCommandAction:action];
    _processingKeyInput = NO;
  }
}

#pragma mark - DDebugExecutionContext

- (NSDocument *)currentDocument
{
  return (NSDocument *)_document;
}

- (NSString *)readArgument:(NSString *)argument
{
  return _currentParsedArgs[argument];
}

- (CGFloat)readArgumentAsNumber:(NSString *)argument
{
  if (NSNumber *const value = DESafeNumber(_currentParsedArgs[argument])) {
    return [value floatValue];
  }
  return 0.;
}

- (DEIdentifier)readArgumentAsIdentifier:(NSString *)argument
{
  if (NSNumber *const value = DESafeNumber(_currentParsedArgs[argument])) {
    return [value deIdentifierValue];
  }
  return DEIdentifierInvalid;
}

- (NSArray<NSString *> *)readRawArguments
{
  return [_argsString componentsSeparatedByCharactersInSet:[NSCharacterSet whitespaceCharacterSet]];
}

- (BOOL)hasValueForArgument:(NSString *)argument
{
  return _currentParsedArgs[argument] != nil;
}

- (DDebugStore *)debugStoreForKey:(NSString *)key
{
  return nil;
}

- (id<DDebugMetaExecutionContext>)metaContext
{
  return self;
}

#pragma mark - DDebugMetaExecutionContext

- (NSDictionary<NSString *, Class /* DDebugCommand */> *)availableCommandsForDocument:(nullable NSDocument *)document
{
  return [_commandController allCommandsForDocument:document];
}

#pragma mark - DEBottomHUDSurface

- (NSString *)title
{
  return @"Debug Console";
}

- (NSImage *)tabIcon
{
  return [NSImage imageWithSystemSymbolName:@"ladybug.fill" accessibilityDescription:@"Tab icon for the debug console"]
    ?: [NSImage new];
}

- (NSUInteger)assetsTotalSize
{
  // no-op, this surface doesn't track or display asset sizes
  return 0;
}

- (void)setHUDAPI:(id<DEBottomHUDSurfaceAPI>)HUDAPI
{
  _hudAPI = HUDAPI;
}

@end
