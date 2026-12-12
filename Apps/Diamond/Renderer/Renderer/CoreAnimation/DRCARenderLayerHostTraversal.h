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
#import <QuartzCore/QuartzCore.h>

#import <RendererBase/DRDefines.h>
#import <RendererBase/DRIdentifier.h>
#import <diamond/foundation/PatchIndexPath.h>

NS_ASSUME_NONNULL_BEGIN

@protocol DRCALayerStorageProtocol;

D_EXTERN BOOL DRCALayerHasOpaquePrivateSublayers(CALayer *layer);

D_EXTERN NSArray<CALayer<DRCALayerStorageProtocol> *> *DRCASemanticSublayers(CALayer<DRCALayerStorageProtocol> *layer);

D_EXTERN CALayer<DRCALayerStorageProtocol> *_Nullable DRCASemanticFindLayerByLegacyIdentifier(
  CALayer<DRCALayerStorageProtocol> *root, DRIdentifier patchID, NSUInteger loopIndex);

D_EXTERN CALayer<DRCALayerStorageProtocol> *_Nullable DRCASemanticFindLayerByPatchIndexPath(
  CALayer<DRCALayerStorageProtocol> *root, const diamond::engine::PatchIndexPath &layerPath);

D_EXTERN NSArray<CALayer<DRCALayerStorageProtocol> *> *
DRCASemanticFindLoopedLayersOf(CALayer<DRCALayerStorageProtocol> *root,
                               const diamond::engine::PatchIndexPath &layerPath);

D_EXTERN void DRCASemanticAppendLayerDescription(CALayer<DRCALayerStorageProtocol> *layer,
                                                 NSUInteger indentation,
                                                 NSMutableString *str);

NS_ASSUME_NONNULL_END
