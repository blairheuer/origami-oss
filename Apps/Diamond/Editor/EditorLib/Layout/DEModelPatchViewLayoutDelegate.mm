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

#import "DEModelPatchViewLayoutDelegate.h"

#import <Model/DEComposition.h>
#import <Model/DEPatchEditorData.h>
#import <Model/DEPatchModel.h>
#import <Model/DEPatchModel+Classifications.h>
#import <Model/DEPatchModel+Search.h>
#import <Model/DEWirelessBroadcastState.h>
#import <Model/DEWirelessBroadcastState+Container.h>

NS_ASSUME_NONNULL_BEGIN

@implementation DEModelPatchViewLayoutDelegate {
  DEPatchContainer *_container;
  DEComposition *_composition;
  DEWirelessBroadcastState *_wirelessBroadcastState;
}

- (instancetype)initWithContainer:(DEPatchContainer *)container composition:(DEComposition *)composition
{
  self = [super init];
  if (self) {
    _container = container;
    _composition = composition;
    _wirelessBroadcastState = [DEWirelessBroadcastState stateForContainer:container composition:composition];
  }
  return self;
}

#pragma mark - DEPatchViewLayoutDelegate

- (NSArray<NSString *> *)componentPrototypesInDependencyOrder
{
  return [_composition componentPrototypesInDependencyOrder];
}

- (NSArray<DEWirelessReceiverOrigin *> *)globalBroadcasterPatches
{
  return _wirelessBroadcastState.globalBroadcasterPatches;
}

- (NSArray<DEWirelessReceiverOrigin *> *)localBroadcasterPatches
{
  return _wirelessBroadcastState.localBroadcasterPatches;
}

- (nullable DEWirelessReceiverOrigin *)receiverOriginForReceiverPatch:(DEIdentifier)identifier
{
  return [_wirelessBroadcastState receiverOriginForReceiverPatch:identifier];
}

- (nullable NSString *)layerNameForPatch:(DEPatchInstance *)patch
{
  if ((patch.isLayerOutput || patch.isLayerBindingOrCombiner) && patch.editorData.layerId != DEIdentifierInvalid) {
    return [_container findPatchWithIdentifier:patch.editorData.layerId].name;
  }
  return nil;
}

@end

NS_ASSUME_NONNULL_END
