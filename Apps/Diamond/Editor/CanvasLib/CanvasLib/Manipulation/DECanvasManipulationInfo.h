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

#ifndef DE_DECanvasManipulationInfo_h
#define DE_DECanvasManipulationInfo_h

#import <CoreGraphics/CoreGraphics.h>
#import <Foundation/Foundation.h>

#import <Model/DEIdentifier.h>
#import <folly/container/F14Map.h>

@class DECanvasEditingLayerInfo;
@class DECanvasLayerModel;

// By having some manipulation information be decoupled from our selection state
// it allows us to reuse the manipulator for things such as tools
@interface DECanvasManipulationInfo : NSObject

+ (instancetype)infoWithLayersToManipulate:(NSArray<DECanvasLayerModel *> *)layers
                               editingInfo:(NSDictionary<NSNumber *, DECanvasEditingLayerInfo *> *)editingInfo
                manipulatedLayerIdentifier:(DEIdentifier)manipulatedLayerIdentifier
                         unionBoundingRect:(CGRect)unionBoundingRect;

@property (nonatomic, readonly, copy) NSArray<DECanvasLayerModel *> *layers;
@property (nonatomic, readonly, copy) NSDictionary<NSNumber *, DECanvasEditingLayerInfo *> *editingInfo;
@property (nonatomic, readonly, assign) DEIdentifier manipulatedLayerIdentifier;
@property (nonatomic, readonly, assign) CGRect unionBoundingRect;

@end

#endif // DE_DECanvasManipulationInfo_h
