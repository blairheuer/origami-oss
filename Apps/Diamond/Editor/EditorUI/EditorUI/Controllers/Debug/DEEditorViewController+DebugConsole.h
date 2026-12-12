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

#import <EditorUI/DEEditorViewController.h>

@class DEEditorFocus;
@class DEEngineBridge;
@class DELayerToPatchesStateManager;
@class DEModelController;
@class DEPatchContainer;
@class DEPortBindingsState;
@class DEValue;
@class DEValueFormatter;
@class DEWirelessBroadcastState;

/**
 These are just properties exposed from the implementation of editor controller so console operations can do more
 */
@interface DEEditorViewController (DebugConsole)

@property (nonatomic, weak) DEEngineBridge *engineBridge;
@property (nonatomic, weak) DEModelController *modelController;
@property (nonatomic, readonly) NSWindow *window;

// Graph Model
@property (nonatomic, copy) DEPatchContainer *currentContainer;
@property (nonatomic, copy) DEWirelessBroadcastState *wirelessBroadcastState;

// Patches
@property (nonatomic, assign) BOOL awaitingPatchLibraryLoading;

// Device
@property (nonatomic, readonly, copy) NSString *deviceColor;

// Other
@property (nonatomic, strong) DEValueFormatter *valueFormatter;

// State
@property (nonatomic, readonly, copy) DEPortBindingsState *bindingsState;
@property (nonatomic, readonly, copy) DELayerToPatchesStateManager *layerToPatchesStateManager;
@property (nonatomic, copy) DEEditorFocus *focus;

// Values we get back from model controller
@property (nonatomic, copy) NSDictionary<NSNumber *, NSArray<DEValue *> *> *observedLoopValues;
@property (nonatomic, copy) NSSet<NSNumber *> *loopedPorts;

@end
