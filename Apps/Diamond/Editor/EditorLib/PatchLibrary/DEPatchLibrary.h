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

#import <Cocoa/Cocoa.h>
#import <DebugCore/DDebugSession.h>
#import <Model/DEExternalComponentClassificator.h>
#import <Model/DEIdentifier.h>
#import <Model/DELibraryInstance.h>
#import <Model/DEPatchType.h>
#import <Model/DEPatchTypeVarianceResolver.h>
#import <Model/DEValueType.h>
#import <Model/DEVectorPatchLookup.h>
#import <PatchLibraryCore/DEPatchLibrarySource.h>
#import <PatchLibraryCore/DEPatchLibrarySourceType.h>
#import <Utils/DDefines.h>

extern NSString *const DEPatchLibraryUpdatedNotification;

@class DComponentReference;
@class DEModelController;
@class DEPatchContainer;
@class DEPatchLibraryInfo;
@class DEPatchLibraryMain;
@class DEPortModel;
@class DESystemInfoModel;
@class DESystemLookup;
@class DEValue;

@interface DEPatchLibrary
  : NSObject <DEVectorPatchLookup, DEExternalComponentClassificator, DEPatchTypeVarianceResolver>

D_INIT_AND_NEW_UNAVAILABLE

+ (instancetype)sharedLibrary;

/*
 This is only used for testing. Please used +sharedLibrary.
 */
- (instancetype)initAndLoadBuiltins:(BOOL)loadBuiltins NS_DESIGNATED_INITIALIZER;

// Add patches
- (DEPatchLibraryMain *)registerLibraryMainAndOverrideInstanceValues:(DEPatchLibraryMain *)main
                                                              system:(DESystemInfoModel *)system
                                                              source:(DEPatchLibrarySource *)source;

- (void)registerLibraryMain:(DEPatchLibraryMain *)libraryMain system:(DESystemInfoModel *)system;
- (void)unregisterExternalLibraryMainWithSystemIdentifier:(NSString *const)systemIdentifier;

// Use this to avoid sending out updated notifications for each patch you register in the block
- (void)registerLibraryPatchGroup:(void (^)(void))block;

// This is mainly used when preventLoadingPatchLibrary is set and is mostly a debugging helper
- (void)registerBuiltinsIfNeeded;

#pragma mark - Prototype

/// Returns the patch info for the default main for the given prototype.
- (DEPatchLibraryInfo *)patchInfoForPrototype:(NSString *)prototype;

/// Returns the default main for the given prototype.
- (DEPatchLibraryMain *)defaultMainForPrototype:(NSString *)prototype;

/// Returns all potential mains for the given prototype.
- (NSArray<DEPatchLibraryMain *> *)mainsWithPrototype:(NSString *)prototype;

/// Returns a new instance for the default main for the given prototype.
- (DELibraryInstance)defaultNewInstanceForPrototype:(NSString *)prototype;

/// The main the patch picker and keyboard shortcuts insert for the prototype when no port asks for a type: the variant
/// marked as the default, else the Number one, else the first. `defaultMainForPrototype:` instead takes the last
/// registered variant when none is marked.
- (DEPatchLibraryMain *)pickerMainForPrototype:(NSString *)prototype;

/// Find a type-variant main for the given prototype and port type.
- (DEPatchLibraryMain *)variantPatchForPrototype:(NSString *)prototype withPortType:(DEValueType)portType;

/// Find a type-variant main for the given prototype and port type/subtype.
- (DEPatchLibraryMain *)variantPatchForPrototype:(NSString *)prototype
                                    withPortType:(DEValueType)portType
                               preferPortSubtype:(DEValueSubtype)preferPortSubtype;

#pragma mark - Component Reference

/// Returns the patch info for the default main for the given component reference.
- (DEPatchLibraryInfo *)patchInfoForComponentReference:(DComponentReference *)componentReference;

/// Returns the default main for the given component reference.
- (DEPatchLibraryMain *)defaultMainForComponentReference:(DComponentReference *)componentReference;

/// Returns all potential mains for the given component reference.
- (NSArray<DEPatchLibraryMain *> *)mainsWithComponentReference:(DComponentReference *)componentReference;

/// Returns a new instance for the default main for the given component reference.
- (DELibraryInstance)defaultNewInstanceForComponentReference:(DComponentReference *)componentReference;

/// Find a type-variant main for the given component reference and port type.
- (DEPatchLibraryMain *)variantPatchForComponentReference:(DComponentReference *)componentReference
                                             withPortType:(DEValueType)portType;

/// Find a type-variant main for the given component reference and port type/subtype.
- (DEPatchLibraryMain *)variantPatchForComponentReference:(DComponentReference *)componentReference
                                             withPortType:(DEValueType)portType
                                        preferPortSubtype:(DEValueSubtype)preferPortSubtype;

#pragma mark -

- (DESystemLookup *)systemLookup;

- (DEPatchLibraryMain *)patchForHotkey:(NSString *)hotkey
                      withModifierMask:(NSEventModifierFlags)modifierMask
                                  port:(DEPortModel *)port;

/**
 * Returns a filtered array of patches that matches the search criteria
 *
 * @param string The search filter text by which the mains will be filtered against. If a library main matches the the search text, it will be included in the resulting array
 * @param type The type of patch that should be returned in the filter. For example, only layer patches will be returned if this value is DEPatchTypeLayer
 * @param platform A string representation of the kind of device. For example, mobile, TV, watch, etc.
 * @param port The port by which the filtered patches should be connected to
 * @param showHidden YES if the shift button is down. NO, otherwise
 * @param modelController manages compositions, patch and connection models
 * @param insertingInComponent YES if the current container is a component. NO, otherwise
 *
 * @return Returns a filtered array of patches
 */
- (NSArray<DEPatchLibraryMain *> *)patchInfosForSearch:(NSString *)string
                                              withType:(DEPatchType)type
                                              platform:(NSString *)platform
                                                  port:(DEPortModel *)port
                                            showHidden:(BOOL)showHidden
                                       modelController:(DEModelController *)modelController
                                  insertingInComponent:(BOOL)insertingInComponent;

- (NSArray<DEPatchLibraryMain *> *)patchInfosForSearch:(NSString *)string
                                              withType:(DEPatchType)type
                                              platform:(NSString *)platform
                                                  port:(DEPortModel *)port
                                            showHidden:(BOOL)showHidden
                                       modelController:(DEModelController *)modelController;

- (BOOL)canEditPatch:(DEPatchInstance *)patch;
- (BOOL)canEditPatchContainer:(DEPatchContainer *)patch;
- (BOOL)canUnlinkPatch:(DEPatchInstance *)patch;
- (BOOL)isBuiltin:(DEPatchInstance *)patch;

- (BOOL)prototype:(NSString *)prototype existInLibrarySource:(DEPatchLibrarySourceType)source;

- (BOOL)prototypeIsPartOfUserLibrary:(NSString *)prototype;

- (BOOL)isCorePatchPrototype:(NSString *)prototype;

/**
 Without modifying the library, we might want to return some patch prototypes with a different starting values
 For example: Having an editor option to create a patch with diferent default values

 This function lets us pass this extra configuration to the library:
 */
- (void)addOverrideValue:(DEValue *)value forPatchPrototype:(NSString *)prototype portTag:(DEIdentifier)portTag;

+ (void)recordRecentPrototype:(NSString *)prototype ofType:(DEPatchType)patchType;
+ (NSArray<NSString *> *)recentPrototypesOfType:(DEPatchType)patchType;

#if DEBUG
- (void)__checkForDuplicateHotkeys;
#endif

- (void)validateRuntimeTypesOfPatchLibrary;

- (BOOL)canChangeTypeOfPatch:(DEPatchInstance *)patchInstance;
- (NSArray<DETypeInfo *> *)supportedTypesForPatch:(DEPatchInstance *)patchInstance;

// These are helper debug functions for the console and should only be used in that context

@end
