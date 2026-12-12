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

@class DEInsertionModel;
@class DEPatchInstance;
@class DEPortModel;
@class DEPortValuesManager;
@class DEValue;

NS_ASSUME_NONNULL_BEGIN

/**
 Custom setter to ensure we keep aspect ratio size when setting values (if needed!)
 */
@interface DEAspectRatioSizeValueSetter : NSObject

+ (instancetype)setterWithOldSize:(DEValue *)oldSize
                    sizeDimension:(DEValue *)sizeDimension
                portValuesManager:(DEPortValuesManager *)manager
                       layerModel:(DEPatchInstance *)layerModel
                         sizePort:(DEPortModel *)sizePort
   currentContainerInsertionModel:(DEInsertionModel *)currentContainerInsertionModel
                        component:(NSUInteger)component;

/**
 The new size value - it may or may not be aspect constrained, but can just be inserted!
 */
@property (nonatomic, readonly, strong) DEValue *sizeValue;

/**
 If this is NSNotFound then you should write sizeValue to the whole port - otherwise write it to this component
 */
@property (nonatomic, readonly, assign) NSUInteger componentToSet;

/**
 If this is set it should be inserted - as it will trigger the aspect ratio constraint to turn off under certain scenarios
 */
@property (nonatomic, readonly, strong) DEInsertionModel *_Nullable mutateAspectRatioConstraintInsertionModel;

@end

NS_ASSUME_NONNULL_END
