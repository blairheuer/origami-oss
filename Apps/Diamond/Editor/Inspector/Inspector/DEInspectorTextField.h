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

#import <DEView/DEView.h>
#import <OrigamiUICore/DEUIWithSizeConstraints.h>
#import <Utils/DDefines.h>

/**
 NOTES:
 1. This is not a direct subclass of NSTextField. Customizing the border, background etc of the text field requires
 a lot of re-implementation of the NSTextField's drawing code.
 2. We hide the units field when the value field becomes first responder. It would be better to have the value field
 not overlap the units field, however I couldn't work out the right combo of custom cell, custom field editor, and focus
 ring to make it all work right. The system still constrains the focus ring size to the field editor size.
 I didn't try messing with clipsToBounds yet.

 TODO:
 1. On enter, we get a -textDidEndEditing: notification, and unhide the units, but we might still be first responder.
 We need to know when we're really **not** first responder anymore.
 */

NS_ASSUME_NONNULL_BEGIN

@interface DEInspectorTextField : DEView <DEUIWithSizeConstraints>

D_INIT_AND_NEW_UNAVAILABLE

D_INIT_WITH_CODER_UNAVAILABLE

- (instancetype)initWithFrame:(CGRect)frame NS_DESIGNATED_INITIALIZER;

@property (nonatomic, copy) NSString *value;

@property (nonatomic, copy) NSString *units;

@property (nonatomic, copy) NSString *prefix;

@property (nullable, nonatomic, copy) NSColor *borderColor;

@property (nullable, nonatomic, copy) NSColor *textColor;

@property (nullable, nonatomic, copy) NSColor *unitsColor;

@property (nullable, nonatomic, copy) NSColor *prefixColor;

@property (nonatomic, assign) BOOL editable;

/// If set to YES when the field becomes the first responder the existing content gets all selected.
/// Default of this property is YES.
@property (nonatomic, assign) BOOL selectAllOnFocus;

/**
 If this is set to YES the units will be hidden and up/down arrows will be shown instead
 */
@property (nonatomic, assign) BOOL showArrows;

@property (nullable, nonatomic, weak) id<NSTextFieldDelegate> delegate;

- (BOOL)isFirstResponder;

/**
 Ugly, but DEInspectorVectorRowController needs this.
 */
- (BOOL)ownsTextField:(NSTextField *)textField;

/**
 Ugly, but forwarding -nextKeyView, -previousKeyView to the underlying text field causes an overrelease deep in
 AppKit when views are removed from superview.

 So... we need to leak the implementation detail and cry a little.
 */
@property (nonatomic, readonly, strong) NSView *viewForKeyViewLoop;

- (void)onUnitsClick:(void (^)(DEInspectorTextField *))block;

- (void)onArrowsClick:(void (^)(DEInspectorTextField *))block;

@end

NS_ASSUME_NONNULL_END
