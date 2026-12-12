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

/**
 A view the renders a hairline border.

 Used as the background of many views in the Inspector.

 It uses a CALayer under the hood, but is a UIView so we can implement -updateLayer
 which allows us to automatically change the border width when switching between screens
 with different DPI.
 */
D_FINAL_CLASS
@interface DEHairlineBorderView : DEView

D_INIT_AND_NEW_UNAVAILABLE

D_INIT_WITH_CODER_UNAVAILABLE

@property (nullable, nonatomic, copy) NSColor *borderColor;

@property (nonatomic, assign) CGFloat cornerRadius;

@end

NS_ASSUME_NONNULL_END
