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

#ifndef DE_DEPatchInsertionControllerProvidesView_h
#define DE_DEPatchInsertionControllerProvidesView_h

#import <Foundation/Foundation.h>

@class NSView;

NS_ASSUME_NONNULL_BEGIN

/**
 Patch insertion controllers can conform to this protocol to provide custom UI for patch insertion
 */
@protocol DEPatchInsertionControllerProvidesView <NSObject>

/**
 This view will always end up being transparent and should not render any background content.
 It can, however, render background for certain parts of the view (e.g. a title bar or a footer).
 The size of this view will be used to draw the dotted insertion outline around, and this view
 will also end up having rounded corners, if needed, to match insertion designs.
 It's valid to return nil here for cases where the insertion isn't ready to show any UI in the patch editor.
 @returns The custom view to show during insertion
 */
- (nullable NSView *)insertionView;

/**
 This is called everytime we do an insertion state update.
 @param boundingRect The rect that fits all patches that are being inserted. CGRectZero if no patches are being inserted yet.
 @returns The size to make the insertion view
 */
- (CGSize)insertionViewSizeForInsertedPatchesBoundingRect:(CGRect)boundingRect;

/**
 This method can usually just return CGPointZero. This means that the inserted patches will be centered
 inside of the insertion view size. If additional values are provided then the patches will be shifted by the offset returned.
 This is useful if your custom view provides UI on one side of the patches and needs to offset them to "feel" centered.
 */
- (CGPoint)additionalPatchInsetsForCustomViewSize:(CGSize)size;

@end

NS_ASSUME_NONNULL_END
#endif // DE_DEPatchInsertionControllerProvidesView_h
