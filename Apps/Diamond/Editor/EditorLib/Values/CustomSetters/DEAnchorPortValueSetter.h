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

#import <Model/DEIdentifier.h>

@class DEPortModel;
@class DERendererInspector;
@class DEValue;
@class DEPatchContainer;

NS_ASSUME_NONNULL_BEGIN

/**
 Helper class to change anchor and optionally update position value of a port
 */
@interface DEAnchorPortValueSetter : NSObject

+ (instancetype)setterWithAnchorValue:(DEValue *)anchor
                                layer:(DEIdentifier)layer
                     currentContainer:(DEPatchContainer *)currentContainer
                           screenSize:(CGSize)screenSize
                    rendererInspector:(DERendererInspector *)rendererInspector
                       updatePosition:(BOOL)updatePosition;

@property (nonatomic, readonly) DEValue *anchorValue;
@property (nonatomic, readonly) DEValue *updatedPositionValue;
@property (nonatomic, readonly, strong) DEPortModel *positionPort;

@end

NS_ASSUME_NONNULL_END
