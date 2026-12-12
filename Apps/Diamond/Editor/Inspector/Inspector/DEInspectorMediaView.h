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

#import <OrigamiUICore/DEUIWithSizeConstraints.h>
#import <Utils/DDefines.h>
#import <ViewUtils/DEControl.h>

@class DEResourceInfo;
@protocol DEInspectorMediaViewDelegate;

NS_ASSUME_NONNULL_BEGIN

D_FINAL_CLASS
@interface DEInspectorMediaView : DEControl <DEUIWithSizeConstraints>

D_INIT_AND_NEW_UNAVAILABLE

- (instancetype)initWithFrame:(CGRect)frame NS_DESIGNATED_INITIALIZER;
- (nullable instancetype)initWithCoder:(NSCoder *)coder NS_UNAVAILABLE;

@property (nonatomic, copy) NSColor *borderColor;

@property (nonatomic, copy) NSImage *image;

@property (nullable, nonatomic, weak) id<DEInspectorMediaViewDelegate> delegate;

/**
 When set the media preview won't be visible but instead the control will render in a mixed/multiple state
 indicating that the content isn't the same
 */
@property (nonatomic, assign) BOOL mixed;

@end

@protocol DEInspectorMediaViewDelegate <NSObject>
- (NSDragOperation)dragOperatorForMediaView:(DEInspectorMediaView *)mediaView;
- (BOOL)mediaView:(DEInspectorMediaView *)mediaView onPerformDragOperation:(id<NSDraggingInfo>)draggingInfo;
- (void)onPasteInMediaView:(DEInspectorMediaView *)mediaView;
- (nullable DEResourceInfo *)resourceInfoForCopyInMediaView:(DEInspectorMediaView *)mediaView;
@end

NS_ASSUME_NONNULL_END
