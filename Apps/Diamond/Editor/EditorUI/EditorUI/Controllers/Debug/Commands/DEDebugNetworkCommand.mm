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

#import "DEDebugNetworkCommand.h"

#import <DebugCore/DebugCore.h>

@implementation DEDebugNetworkCommand {
  DDebugAsyncLog *_asyncLog;
  DDebugCommandMenu *_mainMenu;
  NSPasteboard *_pasteboard;
}

+ (DDebugCommandDefinition *)commandDefinition
{
  return [DDebugCommandDefinition
    definitionWithInvocationCommand:@"monitor-network"
                               type:DDebugCommandTypeGlobal
                        description:@"Allows you to observe network requests/responses inside of Studio."];
}

- (DDebugCommandAction)runWithContext:(id<DDebugExecutionContext>)context output:(id<DDebugConsoleOutput>)output
{
  [output clearScreen];
  [output writeSuccess:@"Network Monitor: Select an option"];
  // Setup our async logger for usage later on
  _asyncLog = [DDebugAsyncLog new];
  // Configure our pasteboard
  _pasteboard = NSPasteboard.generalPasteboard;
  [_pasteboard declareTypes:@[ NSStringPboardType ] owner:self];
  // Setup our main menu
  _mainMenu = [DDebugCommandMenu new];
  // Add other things to monitor here
  [_mainMenu addMenuItem:[DDebugCommandMenuItem menuItemWithLabel:@"Authentication"
                                                           target:self
                                                           action:@selector(monitorAuth:output:)]];
  [_mainMenu addMenuItem:[DDebugCommandMenuItem menuItemWithLabel:@"GraphQL Queries"
                                                           target:self
                                                           action:@selector(monitorGraphQL:output:)]];
  [_mainMenu showMenuWithOutput:output];
  // Wait for a menu selection
  return DDebugCommandActionWaitForTextInput;
}

- (DDebugCommandAction)tickWithContext:(id<DDebugExecutionContext>)context output:(id<DDebugConsoleOutput>)output
{
  [_asyncLog flushLogWithOutput:output];
  return DDebugCommandActionContinue;
}

- (DDebugCommandAction)readInput:(NSString *)input
                         context:(id<DDebugExecutionContext>)context
                          output:(id<DDebugConsoleOutput>)output
{
  if (![_mainMenu handleMenuWithInput:input output:output]) {
    [output clearScreen];
    [output writeWarning:@"Select a valid menu option"];
    [_mainMenu showMenuWithOutput:output];
    return DDebugCommandActionWaitForTextInput;
  }
  return DDebugCommandActionContinue;
}

#pragma mark - Monitor Auth

- (void)monitorAuth:(DDebugCommandMenuItem *)item output:(id<DDebugConsoleOutput>)output
{
  [output clearScreen];
  [output writeSuccess:@"Monitoring for authentication responses:"];
  [output writeNewLine];
  // Register for events
}

- (void)_handleAuthResponse:(id)sender data:(NSData *)data
{
  if (!data) {
    [_asyncLog logWithType:DDebugMessageTypeError message:@"Got no data from auth response"];
  } else {
    NSString *const response = [[NSString alloc] initWithData:data encoding:NSUTF8StringEncoding];
    [_asyncLog logWithType:DDebugMessageTypeSuccess message:@"Got auth response:"];
    [_asyncLog logWithType:DDebugMessageTypeNormal message:@"%@", response];
    [self _copyToPasteboard:response];
  }
}

#pragma mark - Monitor GraphQL

- (void)monitorGraphQL:(DDebugCommandMenuItem *)item output:(id<DDebugConsoleOutput>)output
{
  [output clearScreen];
  [output writeSuccess:@"Monitoring for GraphQL queries:"];
  [output writeNewLine];
  // Register for events
}

- (void)_handleGraphQLResponse:(id)sender data:(NSData *)data
{
  if (!data) {
    [_asyncLog logWithType:DDebugMessageTypeError message:@"Got no data from GraphQL response"];
  } else {
    NSString *const response = [[NSString alloc] initWithData:data encoding:NSUTF8StringEncoding];
    [_asyncLog logWithType:DDebugMessageTypeSuccess message:@"GraphQL response:"];
    [_asyncLog logWithType:DDebugMessageTypeNormal message:@"%@", response];
    [self _copyToPasteboard:response];
  }
}

#pragma mark - Helpers

- (void)_copyToPasteboard:(NSString *)string
{
  // TODO(robwood): I think a custom UI here would be better to truncate but allow you to copy what you need rather
  // than copying to latest all the time
  NSPasteboard *const pasteboard = NSPasteboard.generalPasteboard;
  [pasteboard declareTypes:@[ NSStringPboardType ] owner:self];
  [pasteboard setString:string forType:NSPasteboardTypeString];
  [_asyncLog logWithType:DDebugMessageTypeSuccess message:@"Log was copied to pasteboard"];
}

@end
