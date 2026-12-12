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

#import <Cocoa/Cocoa.h>

/**
 Provides convenience helpers to show messages/alerts on the view controllers window
 */
@interface NSViewController (Sheets)

typedef BOOL (^DEPreferenceReadBlock)(void);
typedef void (^DEPreferenceWriteBlock)(BOOL suppress);

/**
 Shows a modal sheet with a title and a descriptive message. 2 buttons are added and the destructive button is set up
 to respond to ESC automatically. If the destructive button is called then the handler passes YES for cancelled

 @param title The title to display for the message
 @param message The detailed description about what you're telling the user. This should have more detail than title
 @param defaultButton The title of the default button. This is set up to respond to enter/return automatically
 @param destructiveButton The title of the cancel/destructive button. This is set up to respond to escape automatically
 @param completionHandler The block that's invoked when the dialog is dismissed. defaultButtonSelected will be YES if the default button was used
 */
- (void)showModalWithTitle:(NSString *)title
                   message:(NSString *)message
             defaultButton:(NSString *)defaultButton
         destructiveButton:(NSString *)destructiveButton
         completionHandler:(void (^)(BOOL defaultButtonSelected))completionHandler;

/**
 Shows a more complex sheet with the ability to show a checkbox allowing the alert to be hidden in the future.
 This provides hooks to read/write preferences and handles the alert accordingly based on the preference

 @param title The title to display for the message
 @param message The detailed description about what you're telling the user. This should have more detail than title
 @param firstButtonTitle The title of the first button. This is set up to respond to enter/return automatically.
 @param secondButtonTitle The title of the second button. Will be the cancel/destructive button if no third button.
 @param thirdButtonTitle The title of the third button. Will be the cancel/destructive button if specified.
 @param suppressionMessage The title to show next to the checkbox for hiding this alert in the future
 @param readPreferenceBlock A block that should return the value of the preference backing this messages suppresion
 @param writePreferenceBlock A block that will be invoked after the dialog allowing the preference to be updated
 @param completionHandler The block that's invoked when the dialog is dismissed. defaultButtonSelected will be YES if the default button was used
 */
- (void)showModalWithTitle:(NSString *)title
                   message:(NSString *)message
          firstButtonTitle:(NSString *)firstButtonTitle
         secondButtonTitle:(NSString *)secondButtonTitle
          thirdButtonTitle:(NSString *)thirdButtonTitle
        suppressionMessage:(NSString *)suppressionMessage
       readPreferenceBlock:(DEPreferenceReadBlock)readPreferenceBlock
      writePreferenceBlock:(DEPreferenceWriteBlock)writePreferenceBlock
         completionHandler:(void (^)(NSModalResponse modalResponse))completionHandler;

@end
