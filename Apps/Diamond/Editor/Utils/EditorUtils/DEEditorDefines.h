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

typedef NS_ENUM(NSUInteger, DEEditorResponder) {
  // The floating viewer is the responder
  DEEditorResponderViewer,
  // The patch editor is the responder
  DEEditorResponderPatchEditor,
  // Layers means either the layer hierarchy or canvas
  // The events for this are the same
  DEEditorResponderLayers,
};

NSString *NSStringFromDEEditorResponder(DEEditorResponder r);

typedef NS_ENUM(NSUInteger, DEEditorFocusTarget) {
  DEEditorFocusTargetNone = 0, // Used for patch insertion as well

  // Patch Editor
  DEEditorFocusTargetPatch,
  DEEditorFocusTargetPatchTitle,
  DEEditorFocusTargetInputPortValue,
  DEEditorFocusTargetInputPortDot,
  DEEditorFocusTargetOutputPortDot,
  DEEditorFocusTargetSearchBar,

  // Layers/Canvas
  DEEditorFocusTargetCanvasState,
  DEEditorFocusTargetCanvasStateTitle,
  DEEditorFocusTargetText,
  DEEditorFocusTargetLayerSearchResult,
};

extern NSString *const DEKeyboardFlagsChangedNotification;
extern NSString *const DEKeyboardFlagsChangedEventKey;

extern NSString *const DEAssetManagerDocumentSizeChangedNotification;
