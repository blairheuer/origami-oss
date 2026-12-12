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

#import <Model/DEIdentifier.h>

NS_ASSUME_NONNULL_BEGIN

@class DECanvasLayerModel;
@class DECanvasProperty;
@class DEPatchContainer;
@class DEPatchInstance;
@class DEPortModel;
@class DEValue;
@class DREditingLayerInfo;

@protocol DEMainLookup;

@protocol DECanvasPropertyValuesInterface <NSObject>

- (nullable DEPatchContainer *)currentContainer;

- (nullable DECanvasLayerModel *)canvasLayerModelForIdentifier:(DEIdentifier)identifier;

- (DEValue *)valueFromProperty:(DECanvasProperty *)property;

- (nullable DREditingLayerInfo *)layerInfoForEditingForLayerPatch:(DEIdentifier)patch loopIndex:(NSUInteger)loopIndex;

- (nullable DEValue *)valueForPort:(DEPortModel *)port ofPatch:(nullable DEPatchInstance *)patch;

- (CGFloat)deviceScreenScale;

- (CGSize)deviceScreenSize;

- (nullable id<DEMainLookup>)mainLookup;

@end

NS_ASSUME_NONNULL_END
