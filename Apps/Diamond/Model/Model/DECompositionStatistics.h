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

@class DEComposition;

@protocol DEExternalComponentClassificator;
@protocol DEMainLookup;
@protocol DEPortValueReader;

NS_ASSUME_NONNULL_BEGIN

@interface DECompositionStatistics : NSObject

@property (nonatomic, readonly) NSInteger layoutEnabledGroups;
@property (nonatomic, readonly) NSInteger dataPatchOutputConnections;
@property (nonatomic, readonly) NSInteger localLayerComponentInstances;
@property (nonatomic, readonly) NSInteger localPatchComponentInstances;
@property (nonatomic, readonly) NSInteger externalComponentCount;
@property (nonatomic, readonly) NSInteger layerPatchesCount;
@property (nonatomic, readonly) NSInteger maskedLayersCount;
@property (nonatomic, readonly) NSInteger logicPatchesCount;
@property (nonatomic, readonly) NSInteger deviceAPIPatchesCount;
@property (nonatomic, readonly) NSInteger localMainLayerComponents;
@property (nonatomic, readonly) NSInteger localMainPatchComponents;
@property (nonatomic, readonly) NSInteger layerInfoOnLayoutCount;
@property (nonatomic, readonly) NSInteger thirdPartyComponentInstances;
@property (nonatomic, readonly) NSInteger coreSystemComponentInstances;

D_INIT_AND_NEW_UNAVAILABLE

+ (instancetype)statisticsForComposition:(DEComposition *)composition
                         withValueReader:(id<DEPortValueReader>)portValueReader
          externalComponentClassificator:(nullable id<DEExternalComponentClassificator>)externalComponentClassificator
                              mainLookup:(nullable id<DEMainLookup>)mainLookup;

// For the legacy analytics pipeline.
- (NSDictionary<NSString *, id> *)legacyAnalyticsDictionary;

@end

NS_ASSUME_NONNULL_END
