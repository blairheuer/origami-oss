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

#import "DEComponentAlertDialogs.h"

void DEShowDeleteComponentConfirmationAlert(NSArray<DEShowDeleteComponentConfirmationComponent *> *components,
                                            NSWindow *window,
                                            DEShouldDeleteComponentConfirmationDialogCompletion completion)
{
  if (components.count == 0) {
    completion(false);
    return;
  }

  // Even though this function takes an array of components, it currently is never called with more than 1.
  // In the future, this may change, and the wording will need to be updated based on the components passed
  // in and which of them have instances associated, etc.
  NSString *messageText = [NSString
    stringWithFormat:
      NSLocalizedString(
        @"Are you sure you want to remove %1$@ from your document?\n\nThis will convert %2$lu instances of the component into groups.",
        nil),
      components[0].name,
      (unsigned long)components[0].numberOfInstances];

  NSAlert *deletionConfirmationAlert = [NSAlert new];
  deletionConfirmationAlert.alertStyle = NSAlertStyleWarning;
  deletionConfirmationAlert.messageText = NSLocalizedString(messageText, nil);
  [deletionConfirmationAlert addButtonWithTitle:NSLocalizedString(@"OK", nil)];
  [deletionConfirmationAlert addButtonWithTitle:NSLocalizedString(@"Cancel", nil)];

  [deletionConfirmationAlert beginSheetModalForWindow:window
                                    completionHandler:^(NSModalResponse returnCode) {
                                      // Cancel
                                      if (returnCode == NSAlertSecondButtonReturn) {
                                        completion(false);
                                        return;
                                      }

                                      // Delete
                                      completion(true);
                                    }];
}
