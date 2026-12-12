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

#import <Utils/DDefines.h>

@class DELayer;
@class DELayerHierarchyEdit;

NS_ASSUME_NONNULL_BEGIN

D_FINAL_CLASS
@interface DELayerHierarchyDiff : NSObject

D_INIT_AND_NEW_UNAVAILABLE

/**
 Computes the minimal edit script between two versions of the same Layer Hierarchy

 @param old the previous version of the layer hierarchy
 @param updated the updated version of the layer hierarchy
 @return a list of edit operations to perform in the old Layer Hierarchy in order to transform it into updated one.
 */
+ (NSArray<DELayerHierarchyEdit *> *)editScriptFrom:(DELayer *)old to:(DELayer *)updated;

@end

NS_ASSUME_NONNULL_END
