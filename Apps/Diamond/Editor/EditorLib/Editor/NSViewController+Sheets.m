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

#import "NSViewController+Sheets.h"

#import <DEReportObjC/DEReportObjC.h>

@implementation NSViewController (Sheets)

- (void)showModalWithTitle:(NSString *)title
                   message:(NSString *)message
             defaultButton:(NSString *)defaultButton
         destructiveButton:(NSString *)destructiveButton
         completionHandler:(void (^)(BOOL))completionHandler
{
  NSParameterAssert(completionHandler);
  DEReportMustFixIfNil(self.view.window, @"Trying to show a sheet from a VC without a window");

  NSAlert *alert = [NSAlert new];
  alert.messageText = title;
  alert.informativeText = message;
  [alert addButtonWithTitle:defaultButton];
  [alert addButtonWithTitle:destructiveButton].keyEquivalent = @"\e"; // escape

  [alert beginSheetModalForWindow:self.view.window
                completionHandler:^(NSModalResponse returnCode) {
                  BOOL cancelled = returnCode != NSAlertFirstButtonReturn;
                  completionHandler(cancelled);
                }];
}

- (void)showModalWithTitle:(NSString *)title
                   message:(NSString *)message
          firstButtonTitle:(NSString *)firstButtonTitle
         secondButtonTitle:(NSString *)secondButtonTitle
          thirdButtonTitle:(NSString *)thirdButtonTitle
        suppressionMessage:(NSString *)suppressionMessage
       readPreferenceBlock:(DEPreferenceReadBlock)readPreferenceBlock
      writePreferenceBlock:(DEPreferenceWriteBlock)writePreferenceBlock
         completionHandler:(void (^)(NSModalResponse))completionHandler
{
  NSParameterAssert(readPreferenceBlock);
  NSParameterAssert(writePreferenceBlock);
  NSParameterAssert(completionHandler);
  DEReportMustFixIfNil(self.view.window, @"Trying to show a sheet from a VC without a window");

  // First see if this message has already been suppressed. If it HAS then we can short-circuit
  BOOL suppressed = readPreferenceBlock();
  if (suppressed) {
    // Currently considered to be the default button when suppressed
    completionHandler(NSAlertFirstButtonReturn);
    return;
  }

  NSAlert *alert = [NSAlert new];
  alert.messageText = title;
  alert.informativeText = message;

  DEReportMustFixIfNot(firstButtonTitle.length, @"Must have at least one button.");
  [alert addButtonWithTitle:firstButtonTitle];

  void (^makeDestructive)(NSButton *) = ^(NSButton *button) {
    button.keyEquivalent = @"\e"; // escape
  };

  BOOL hasSecondButton = secondButtonTitle.length > 0;
  BOOL hasThirdButton = thirdButtonTitle.length > 0;
  DEReportMustFixIfNot(!hasThirdButton || hasSecondButton, @"Cannot have a third button without a second button.");

  if (hasSecondButton) {
    NSButton *secondButton = [alert addButtonWithTitle:secondButtonTitle];
    if (!hasThirdButton) {
      makeDestructive(secondButton);
    }
  }

  if (hasThirdButton) {
    NSButton *thirdButton = [alert addButtonWithTitle:thirdButtonTitle];
    makeDestructive(thirdButton);
  }

  alert.showsSuppressionButton = YES;
  alert.suppressionButton.title = suppressionMessage;

  [alert beginSheetModalForWindow:self.view.window
                completionHandler:^(NSModalResponse returnCode) {
                  // Update our preference
                  writePreferenceBlock(alert.suppressionButton.state == NSControlStateValueOn);

                  // Call our handler
                  completionHandler(returnCode);
                }];
}

@end
