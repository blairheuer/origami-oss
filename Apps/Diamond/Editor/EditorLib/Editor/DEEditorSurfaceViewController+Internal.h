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

#import <EditorLib/DEEditorSurfaceViewController.h>

@interface DEEditorSurfaceViewController (Internal)

// These are all the properties under the Updates section of DEEditorSurfaceViewController.h
// We make them readwrite so the root editor can set them without allowing surfaces to
@property (nonatomic, readwrite, copy) DEPatchContainer *currentContainer;
@property (nonatomic, readwrite, copy) DEEditorFocus *focus;
@property (nonatomic, readwrite, copy) DEWirelessBroadcastState *wirelessBroadcastState;
@property (nonatomic, readwrite, copy) DEPortBindingsState *bindingsState;
@property (nonatomic, readwrite, copy) DELayerToPatchesState *layerToPatchesState;
@property (nonatomic, readwrite, copy) DECanvasStateModel *canvasState;
@property (nonatomic, readwrite, copy) DEDeviceInfo *device;
@property (nonatomic, readwrite, copy) NSString *deviceColor;
@property (nonatomic, readwrite, copy) DESystemLookup *systemLookup;
@property (nonatomic, readwrite, copy) DEPatchPrototypeNameLookup *prototypeNameLookup;
@property (nonatomic, readwrite, copy) NSDictionary<NSNumber *, NSArray<DEValue *> *> *observedLoopValues;
@property (nonatomic, readwrite, assign) BOOL interfaceHidden;
@property (nonatomic, readwrite, copy) DIdentifierDictionary<NSNumber *> *evaluationTimes;

@end
