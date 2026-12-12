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

@class DEDeviceInfo;
@class DEModelController;
@class DEPortModel;
@class DESystemLookup;
@class NSMenu;
@class NSWindow;

NS_ASSUME_NONNULL_BEGIN

/**
 Provides DEPatchPickerSectionController with an API to get information from the picker itself.
 */
@protocol DEPatchPickerSectionControllerPickerInterface <NSObject>

// The model controller is needed here for the patch library (so it can load/manage patches)
@property (nonatomic, readonly, weak) DEModelController *modelController;
// Returns whether the current container is a root or inside of a component
@property (nonatomic, readonly, assign) BOOL isInsertingIntoComponent;
// The current port (input or output) that was focused when insertion began
@property (nonatomic, readonly, strong) DEPortModel *portForInsertion;
// The current device can be used to filter out certain patches
@property (nonatomic, readonly, strong) DEDeviceInfo *currentDevice;
// If YES, then this shouldn't filter out patches that don't match certain devices etc.
@property (nonatomic, readonly, assign) BOOL includeHiddenItems;
// The current device can be used to filter out certain patches
@property (nonatomic, readonly, strong) DESystemLookup *systemLookup;
// This is primarily used for analytics
@property (nonatomic, readonly, strong) NSString *documentIdentifier;
@property (nullable, nonatomic, readonly, strong) NSString *previousDocumentIdentifier;

// Events that can be triggered by a picker section
- (void)cancelInsertion;

// Commit the current patches from the insertion state and end insertion
- (void)commitInsertion;

/**
 This can be used to get a menu for selecting a layer in the current container. It's the same menu that patches such as Interaction show.
 */
- (NSMenu *)layerSelectMenuForCurrentContainerWithTarget:(id)target action:(SEL)action;
// Given a patch ID, this can be used to get the prototype. Mainly useful for analytics
- (nullable NSString *)prototypeOfPatchInCurrentContainer:(DEIdentifier)patchIdentifier;

// This should be used sparingly, but the picker may not be the main editor window and in some
// cases we need this (e.g. for showing alerts)
- (NSWindow *)mainEditorWindow;

@end

NS_ASSUME_NONNULL_END
