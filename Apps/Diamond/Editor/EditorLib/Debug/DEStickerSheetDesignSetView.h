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

#import <DYDesktop/DYView.h>
#import <Utils/DDefines.h>

NS_ASSUME_NONNULL_BEGIN

@class DEStickerSheetDesignSet;
@class DYContainer;

/**
 View to render a selected design set and components in all supported theme modes
 */
@interface DEStickerSheetDesignSetView : DYView

D_INIT_AND_NEW_UNAVAILABLE
D_INIT_WITH_CODER_UNAVAILABLE
D_INIT_WITH_FRAME_UNAVAILABLE

// This view is designed to be part of layout.
// you must set the layoutNode size and call -setNeedsLayout to ensure this view renders correctly
@property (nonatomic, readonly, strong) DYContainer *layoutNode;

- (instancetype)initWithFrame:(CGRect)frame designSet:(DEStickerSheetDesignSet *)designSet NS_DESIGNATED_INITIALIZER;

@end

NS_ASSUME_NONNULL_END
