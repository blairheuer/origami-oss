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

#import <optional>

#import <Foundation/Foundation.h>

#import <EditorLib/DEPortValueComponentStylingAttributes.h>
#import <Utils/DDefines.h>

@class DEPortModel;

NS_ASSUME_NONNULL_BEGIN

/**
 * DEPatchViewLayout composes DEPortViewLayouts. Each port layout paints its own dimensions based on the DEPortModel
 * it is instantiated with. The DEPatchViewLayout will assign it an origin, and neither will use views to measure
 * the dimensions. DEPatchPortViews will only be initialized with already measured DEPortViewLayouts.
 */
@interface DEPortViewLayout : NSObject

D_INIT_AND_NEW_UNAVAILABLE

@property (nonatomic, readonly, strong) DEPortModel *portModel;
@property (nonatomic, readonly, assign) BOOL isInput;
@property (nonatomic, readonly, strong) NSAttributedString *attributedName;
@property (nonatomic, readonly, assign) DEPortValueLocation location;
@property (nonatomic, readonly, assign) CGRect portDotFrame;
@property (nonatomic, readonly, assign) CGRect valueViewFrame;
@property (nonatomic, readonly, assign) CGRect nameFrame;
@property (nonatomic, readonly, assign) CGRect frame;
@property (nonatomic, readonly, assign) CGFloat extraWidth;
@property (nonatomic, readonly, assign) std::optional<CGSize> customSize;
@property (nonatomic, readonly, assign) BOOL overrideHiddenValue;

- (instancetype)initWithPortModel:(DEPortModel *)portModel
                          isInput:(BOOL)isInput
                         location:(DEPortValueLocation)location
                       extraWidth:(CGFloat)extraWidth
              overrideHiddenValue:(BOOL)overrideHiddenValue NS_DESIGNATED_INITIALIZER;

- (instancetype)withExtraWidth:(CGFloat)extraWidth;

- (void)setOrigin:(CGPoint)origin;

@end

NS_ASSUME_NONNULL_END
