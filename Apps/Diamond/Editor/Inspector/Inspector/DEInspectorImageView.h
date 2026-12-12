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
#import <Utils/DDefines.h>

NS_ASSUME_NONNULL_BEGIN

D_FINAL_CLASS
@interface DEInspectorImageView : DEView

D_INIT_WITH_CODER_UNAVAILABLE

D_INIT_WITH_FRAME_UNAVAILABLE

- (instancetype)init NS_DESIGNATED_INITIALIZER;

@property (nullable, nonatomic, strong) NSImage *image;

// See CALayer.h
@property (nullable, nonatomic, copy) NSString *contentsGravity; // Default: kCAGravityResizeAspectFill

@property (nullable, nonatomic, copy) NSColor *borderColor; // Default: nil

@property (nonatomic, assign) CGFloat cornerRadius; // Default: 0

/**
 For multiple selection in a mixed state we disable this
 */
@property (nonatomic, assign) BOOL showCheckerboardBackground;

@end

NS_ASSUME_NONNULL_END
