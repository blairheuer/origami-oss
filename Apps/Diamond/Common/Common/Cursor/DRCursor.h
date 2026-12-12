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

#import <Foundation/Foundation.h>

#if !TARGET_OS_IPHONE

#import <AppKit/NSCursor.h>
#import <AppKit/NSImage.h>

NS_ASSUME_NONNULL_BEGIN

@interface DRCursorContextTag : NSString
@end

@interface DRCursor : NSObject

@property (class, readonly, strong) DRCursor *arrowCursor;
@property (class, readonly, strong) DRCursor *IBeamCursor;
@property (class, readonly, strong) DRCursor *pointingHandCursor;
@property (class, readonly, strong) DRCursor *closedHandCursor;
@property (class, readonly, strong) DRCursor *openHandCursor;
@property (class, readonly, strong) DRCursor *resizeLeftCursor;
@property (class, readonly, strong) DRCursor *resizeRightCursor;
@property (class, readonly, strong) DRCursor *resizeLeftRightCursor;
@property (class, readonly, strong) DRCursor *resizeUpCursor;
@property (class, readonly, strong) DRCursor *resizeDownCursor;
@property (class, readonly, strong) DRCursor *resizeUpDownCursor;
@property (class, readonly, strong) DRCursor *crosshairCursor;
@property (class, readonly, strong) DRCursor *disappearingItemCursor;
@property (class, readonly, strong) DRCursor *operationNotAllowedCursor;
@property (class, readonly, strong) DRCursor *dragLinkCursor;
@property (class, readonly, strong) DRCursor *dragCopyCursor;
@property (class, readonly, strong) DRCursor *contextualMenuCursor;
@property (class, readonly, strong) DRCursor *IBeamCursorForVerticalLayout;

@property (class, readonly, strong) DRCursorContextTag *viewerTag;

/* The native NSCursor backing the DRCursor.
 */
@property (readonly, strong) NSCursor *cursor;

/* Hides the cursor. Unlike NSCursor's hide, this does not need to be balanced; a cursor's hidden state is binary.
 */
+ (void)hide;
+ (void)hide:(DRCursorContextTag *_Nullable)tag;

/* Unhides the cursor. Unlike NSCursor's unhide, this does not need to be balanced; a cursor's hidden state is binary.
 */
+ (void)unhide;
+ (void)unhide:(DRCursorContextTag *_Nullable)tag;

+ (void)pop;

/// Sets the active tag and will restore previous cursor, if any.
+ (void)setActiveTag:(DRCursorContextTag *)tag;
/// Clears the active tag, if it is the active tag, and will reset cursor.
+ (void)clearActiveTag:(DRCursorContextTag *)tag;

+ (BOOL)isHidden;

/* Returns the application's current cursor, wrapped in a DRCursor. If the cursor was not set using DRCursor, the function will return nil.
 */
+ (nullable instancetype)currentCursor;

- (instancetype)initWithImage:(NSImage *)newImage hotSpot:(NSPoint)point;
- (void)push;
- (void)pop;
- (void)set;
- (void)set:(DRCursorContextTag *_Nullable)tag;

@end

NS_ASSUME_NONNULL_END

#endif
