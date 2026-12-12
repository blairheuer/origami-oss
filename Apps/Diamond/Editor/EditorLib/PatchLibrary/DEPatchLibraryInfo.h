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

#import <Model/DComponentReference.h>
#import <Model/DEIdentifier.h>
#import <Model/DEPatchEditorDataLibraryInfoExample.h>
#import <Model/DEPatchType.h>
#import <Model/DEValueType.h>
#import <PatchLibraryCore/DEPatchLibrarySource.h>

@protocol DEPatchMain;

enum class DEPatchLibraryInfoSpecialBehavior {
  None,
  ChooseImageFile,
  ChooseLiveImageFile,
  ChooseVideoFile,
};

@interface DEPatchLibraryInfo : NSObject

+ (instancetype)infoForPatch:(id<DEPatchMain>)patch
                    metadata:(NSDictionary<NSString *, id> *)metadata
                  fromSource:(DEPatchLibrarySource *)source
             specialBehavior:(DEPatchLibraryInfoSpecialBehavior)specialBehavior;

@property (nonatomic, readonly, assign) DEIdentifier identifier;
@property (nonatomic, readonly, copy) DEPatchLibrarySource *source;
@property (nonatomic, readonly, assign) DEPatchType type;
@property (nonatomic, readonly, copy) NSString *prototype;
@property (nonatomic, readonly, copy) DComponentReference *componentReference;
@property (nonatomic, readonly, assign) DEValueType variantType;
@property (nonatomic, readonly, assign) DEValueSubtype variantSubType;
@property (nonatomic, readonly, assign) BOOL isDefaultVariant;
@property (nonatomic, readonly, assign) BOOL isEphemeral;
@property (nonatomic, readonly, assign) DEPatchLibraryInfoSpecialBehavior specialBehavior;
@property (nonatomic, readonly, assign) BOOL useNewDocumentation;

@property (nonatomic, readonly, copy) NSString *name;
@property (nonatomic, readonly, copy) NSString *about;
@property (nonatomic, readonly, copy) NSString *details;

@property (nonatomic, readonly, copy) NSArray<NSString *> *aliases;
@property (nonatomic, readonly, copy) NSArray<NSString *> *hotkeys;
@property (nonatomic, readonly, copy) NSArray<NSString *> *tags;

@property (nonatomic, readonly, copy) NSArray<NSString *> *relatedPatches;
@property (nonatomic, readonly, copy) NSArray<NSString *> *relatedLayers;

@property (nonatomic, readonly, copy) NSArray<DEPatchEditorDataLibraryInfoExample *> *embeddedExamples;
@property (nonatomic, readonly, copy) NSDictionary<NSString *, NSString *> *exampleImages;
@property (nonatomic, readonly, copy) NSDictionary<NSString *, id> *exampleImageProps;
@property (nonatomic, readonly, assign) BOOL disableGeneratedPreviewImages;
@property (nonatomic, readonly, assign) BOOL previewImagesDarkWash;
@property (nonatomic, readonly, assign) BOOL disablePreviewImagesStyling;
@property (nonatomic, readonly, assign) BOOL availableInComponentsOnly;

@property (nonatomic, readonly, copy) NSArray<NSString *> *portNames;

@property (nonatomic, readonly, copy) NSArray<NSString *> *inputPortNames;
@property (nonatomic, readonly, copy) NSArray<NSString *> *inputPortCategories;
@property (nonatomic, readonly, copy) NSArray<NSString *> *inputPortDescriptions;

@property (nonatomic, readonly, copy) NSArray<NSString *> *outputPortNames;
@property (nonatomic, readonly, copy) NSArray<NSString *> *outputPortCategories;
@property (nonatomic, readonly, copy) NSArray<NSString *> *outputPortDescriptions;

// Constants shared with DEDeviceInfo: Android, iOS, tvOS, etc
@property (nonatomic, readonly, copy) NSString *platform;
// Constants shared with DEDeviceInfo: Mobile, Desktop, etc
@property (nonatomic, readonly, copy) NSString *deviceType;
// The design system this belongs to, either a built-in one like iOS or Material, or a supplimentary one
@property (nonatomic, readonly, copy) NSString *system;
// The category to group this under in pickers.
@property (nonatomic, readonly, copy) NSString *category;

// Returns the first shortcut string formatted for display
- (NSString *)shortcutString;

// Multiple checks to see if this info should use new documentation, either due to innate simplicity,
// being builtin, or being explicitly opted in.
- (BOOL)styleWithNewDocumentation;
- (BOOL)styleWithOldDocumentation;

// Tells if the library item has a virtual sublayer prototype prefix.
- (BOOL)isVirtualLayer;

@property (nonatomic, readonly, copy) NSString *pickerSource;
@property (nonatomic, readonly, copy) NSString *pickerCategory;

@end
