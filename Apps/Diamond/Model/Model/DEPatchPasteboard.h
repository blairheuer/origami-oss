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

#import <Model/DIdentifierMutableDictionary.h>
#import <Utils/DDefines.h>

@class DEComponentAndValues;
@class DEExternalComponent;
@class DELayerHierarchy;
@class DEPatchGraph;
@class DEResourceInfo;
@class DEValue;

NS_ASSUME_NONNULL_BEGIN

D_FINAL_CLASS
@interface DEPatchPasteboard : NSObject <NSCopying>

@property (nullable, nonatomic, readonly, copy) DEPatchGraph *graph;
@property (nullable, nonatomic, readonly, copy) DELayerHierarchy *hierarchy;
@property (nullable, nonatomic, readonly, copy) DIdentifierDictionary<DEValue *> *values;
@property (nullable, nonatomic, readonly, copy) NSArray<DEResourceInfo *> *resources;
/** The temporary location where resources are stored during copying. */
@property (nullable, nonatomic, readonly, copy) NSURL *resourcesCachePath;
@property (nullable, nonatomic, readonly, copy) NSDictionary<NSString *, DEExternalComponent *> *externalComponents;
@property (nullable, nonatomic, readonly, copy) NSDictionary<NSString *, DEComponentAndValues *> *documentComponents;

D_INIT_AND_NEW_UNAVAILABLE

- (instancetype)initWithGraph:(nullable DEPatchGraph *)graph
                    hierarchy:(nullable DELayerHierarchy *)hierarchy
                       values:(nullable DIdentifierDictionary<DEValue *> *)values
                    resources:(nullable NSArray<DEResourceInfo *> *)resources
           resourcesCachePath:(nullable NSURL *)resourcesCachePath
           externalComponents:(nullable NSDictionary<NSString *, DEExternalComponent *> *)externalComponents
           documentComponents:(nullable NSDictionary<NSString *, DEComponentAndValues *> *)documentComponents
  NS_DESIGNATED_INITIALIZER NS_SWIFT_NONISOLATED;

@end

NS_ASSUME_NONNULL_END
