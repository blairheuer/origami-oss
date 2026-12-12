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
#import <ViewUtils/DEButton.h>

typedef NS_ENUM(NSInteger, DEInspectorAnchorMode) {
  DEInspectorAnchorModeDefault,
  DEInspectorAnchorModePositionUpdate,
};

@protocol DEInspectorAnchorViewDelegate;

/**
 This sends actions for DEControlEventValueChanged when the selection changes from user interaction
 (clicking, selecting a dot in the grid).
 */
NS_ASSUME_NONNULL_BEGIN

D_FINAL_CLASS
@interface DEInspectorAnchorView : DEButton <DEUIWithSizeConstraints>

D_INIT_AND_NEW_UNAVAILABLE

D_INIT_WITH_CODER_UNAVAILABLE

- (instancetype)initWithFrame:(CGRect)frame NS_DESIGNATED_INITIALIZER;

@property (nullable, nonatomic, copy) NSColor *borderColor;

@property (nullable, nonatomic, copy) NSColor *selectedColor;

@property (nullable, nonatomic, weak) id<DEInspectorAnchorViewDelegate> delegate;

@property (nonatomic, readonly) DEInspectorAnchorMode mode;

@property (nonatomic, assign) BOOL allowPositionUpdate;

/**
 The current value for the control. In actions for DEControlEventValueChanged, this has already
 been changed to reflect the updated value.
 */
@property (nonatomic, assign) CGPoint point;

/**
 When this is set the control will not render a 'selected' state (i.e. no selection dot will be visible)
 */
@property (nonatomic, assign) BOOL mixed;

@end

NS_ASSUME_NONNULL_END

/**
 If the Anchor view supports "Update Position" mode, the delegate notifies of this change.
 */
@protocol DEInspectorAnchorViewDelegate <NSObject>
- (void)anchorView:(DEInspectorAnchorView *)anchorView modeChanged:(DEInspectorAnchorMode)mode;
@end
