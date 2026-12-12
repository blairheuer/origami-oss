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

#import <set>

#import <Foundation/Foundation.h>

#import <EngineTypeAdapter/objc_collections_interop.h>
#import <Model/DEIdentifier.h>
#import <diamond/foundation/layer_ports.h>

typedef diamond::engine::LayerPorts::LayerPortTag DELayerPortTag;

// These mirror tags in Engine/splitter.h

typedef NS_ENUM(DEIdentifier, DESplitterPortTag) {
  DESplitterPortTagInput = 1,
  DESplitterPortTagResult = 2,
};

// These mirror tags in Engine/wireless_patches.h

typedef NS_ENUM(DEIdentifier, DEWirelessPortTag) {
  DEWirelessPortTagInput = 1,
  DEWirelessPortTagResult = 2,
};

// These mirror tags defined in Engine/ScrollPatch.h

typedef NS_ENUM(DEIdentifier, DENewScrollPortTag) {
  DENewScrollPortTagContentLayer = 100,
  DENewScrollPortTagScrollX = 1010,
  DENewScrollPortTagScrollY = 1011,

  DENewScrollPortTagOutputX = 1000,
  DENewScrollPortTagOutputY = 1001,
};

typedef NS_ENUM(DEIdentifier, DENewScrollSettingsPortTag) {
  DENewScrollSettingsPortTagJumpStyleX = 1020,
  DENewScrollSettingsPortTagJumpStyleY = 1021,
};

// These mirror tags defined in Engine/interaction_patch.h

typedef NS_ENUM(DEIdentifier, DEInteractionPortTag) {
  DEInteractionPortTagLayerId = 100,

  DEInteractionPortTagDown = 1001,
  DEInteractionPortTagTap = 1003,
};

// These mirror tags defined in Patches/Drag.diamond

typedef NS_ENUM(DEIdentifier, DEDragPortTag) {
  DEDragPortTagLayerId = 102,

  DEDragPortTagPosition = 101,
};

// These mirror tags defined in Engine/hover_patch.h

typedef NS_ENUM(DEIdentifier, DEHoverPortTag) {
  DEHoverPortTagLayerId = 100,

  DEHoverPortTagHover = 1001,
};

// These mirror tags defined in Patches/Origami/PopSwitch.diamond

typedef NS_ENUM(DEIdentifier, DEPopSwitchPortTag) {
  DEPopSwitchPortTagGesture = 10,
  DEPopSwitchPortTagStartValue = 11,
  DEPopSwitchPortTagEndValue = 12,

  DEPopSwitchPortTagValue = 110,
  DEPopSwitchPortTagProgress = 111,
  DEPopSwitchPortTagOnOff = 112,
};

typedef NS_ENUM(DEIdentifier, DETransitionPortTag) {
  DETransitionPortTagProgress = 1,
  DETransitionPortTagStartValue = 2,
  DETransitionPortTagEndValue = 3,
  DETransitionPortTagOutput = 100,
};

typedef NS_ENUM(DEIdentifier, DECombinerPortTag) {
  DECombinerPortTagProgress = 1,
  DECombinerPortTagStartValue = 2,
  DECombinerPortTagValue = 3,
  DECombinerPortTagType = 4,
  DECombinerPortTagOutput = 100,
};

// These mirror tags defined in Patches/Origami/Comment.diamond
typedef NS_ENUM(DEIdentifier, DENotePortTag) {
  DECommentPortTagSize = 1,
  DECommentPortTagColor = 2,
};

// These mirror tags defined in structure_path.h
typedef NS_ENUM(DEIdentifier, DESetValueForKeyPortTag) {
  DESetValueForKeyPortTagObject = 1,
  DESetValueForKeyPortTagKey = 2,
  DESetValueForKeyPortTagValue = 3,

  DESetValueForKeyPortTagResult = 100,
};

typedef NS_ENUM(DEIdentifier, DELoopBuilderPortTag) {
  DELoopBuilderPortTagIndex = 100,
  DELoopBuilderPortTagOutput = 101,
};

// These port tags map to all the screen layers (iOS, Android and Desktop)
typedef NS_ENUM(DEIdentifier, DEScreenPortTag) {
  DEScreenPortTagPresent = 101,
  DEScreenPortTagDismiss = 102,
  DEScreenPortTagTransition = 103,
  DEScreenPortTagStartState = 105,
  DEScreenPortTagOutputProgress = 1001,
  DEScreenPortTagOutputPresented = 1002,
};

// These mirror tags defined in Patches/Origami/HitArea.diamond
typedef NS_ENUM(DEIdentifier, DEHitAreaPortTag) {
  DEHitAreaPortTagSetupMode = 101,
};

typedef NS_ENUM(DEIdentifier, DELoopMutationPortTag) {
  DELoopMutationPortTagInput = 100,
  DELoopMutationPortTagItem = 200,
  DELoopMutationPortTagIndex = 300,
  DELoopMutationPortTagOperate = 400,
  DELoopMutationPortTagOutput = 1000,
  DELoopMutationPortTagIndexOutput = 2000,
};

/// Returns the set of port tags associated with text attributes.
const std::set<DEIdentifier> &textAttributedPortTags(void);
