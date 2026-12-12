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

#import <QuartzCore/QuartzCore.h>

#import <RendererBase/DRDefines.h>
#import <Utils/DDefines.h>

#import "DRCACompositingContinuityLayer.h"
#import "DRCAHostLayer.h"
#import "DRCAWrapperLayer.h"

NS_ASSUME_NONNULL_BEGIN

@protocol DRCALayerStorageProtocol;

D_FINAL_CLASS
@interface DRCARenderLayerHost : NSObject

@property (nonatomic, readonly, strong) CALayer<DRCALayerStorageProtocol> *contentLayer;
@property (nullable, nonatomic, readonly, strong) DRCAHostLayer *hostLayer;
@property (nullable, nonatomic, readonly, strong) DRCACompositingContinuityLayer *continuityLayer;
@property (nullable, nonatomic, readonly, strong) DRCAWrapperLayer *wrapperLayer;
@property (nonatomic, readonly, strong) CALayer<DRCALayerStorageProtocol> *layerToInsert;
@property (nonatomic, readonly, strong) CALayer<DRCALayerStorageProtocol> *effectsLayer;
@property (nonatomic, readonly, strong) CALayer<DRCALayerStorageProtocol> *contentChildrenLayer;

D_INIT_AND_NEW_UNAVAILABLE

- (instancetype)initWithContentLayer:(CALayer<DRCALayerStorageProtocol> *)contentLayer
                           hostLayer:(nullable DRCAHostLayer *)hostLayer
                     continuityLayer:(nullable DRCACompositingContinuityLayer *)continuityLayer
                        wrapperLayer:(nullable DRCAWrapperLayer *)wrapperLayer NS_DESIGNATED_INITIALIZER;

- (void)applyEffectTopology;
- (void)applyModelSublayers:(NSArray<CALayer<DRCALayerStorageProtocol> *> *)modelSublayers;

@end

NS_ASSUME_NONNULL_END
