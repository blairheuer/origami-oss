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

#import <Inspector/DEInspectorTextField.h>

/**
 Exposes some useful information for subclasses that shouldn't be accessible for the public API
 */
@interface DEInspectorTextField (Subclass)

@property (nonatomic, readonly) NSTextField *underlyingTextField;

// These events usually no-op in the super class but allow us to hook into core parts of text editing
// without re-implementing a lot of the core layout + behavior
- (void)textDidChange:(NSTextField *)textField;
- (void)textFieldDidBecomeFirstResponder:(NSTextField *)field;
- (void)textFieldDidResignFirstResponder:(NSTextField *)field;

// If this returns NO then the default NSTextField behavior will be used
- (BOOL)handleCommandWithSelector:(SEL)selector;

@end
