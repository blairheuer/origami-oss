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

#import <PatchPickerCore/DEPatchPickerType.h>

#import "DEPatchPickerSectionControllerPickerInterface.h"

@class DEPatchLibrary;

NS_ASSUME_NONNULL_BEGIN

/**
 Defines if this controller should be attached to a specific element in a surface
 in which case it will render with some visual attachment the item in that surface.
 */
typedef NS_ENUM(NSUInteger, DEPatchPickerSectionAttachment) {
  DEPatchPickerSectionAttachmentNone,
  DEPatchPickerSectionAttachmentPatchEditor,
};

/**
 A patch picker section controller is the main object responsible for managing state while the picker is open.
 By default, a patch picker section fits into the standard UI of the picker and will be delegated to for things like
 what data should populate the UI, filtering etc. Each section controller should return a DEPatchPickerType so that
 a section controller can be referenced without knowing the specific instance of the controller.

 A section also needs to decide how it's going to render. If it doesn't then the picker will throw an assertion for this section.

 If the section wants to just provide item models and delegate UI and layout to the picker, then it should conform to DEPatchPickerSectionControllerProvidesItems.
 TODO(Stack): For custom UI, there will be a different protocol DEPatchPickerSectionControllerProvidesUI but this is not implemented yet
 */
@protocol DEPatchPickerSectionController <NSObject>

#pragma mark - Section Properties

@property (nonatomic, readonly, assign) DEPatchPickerType sectionType;

@property (nonatomic, readonly, assign) DEPatchPickerSectionAttachment attachmentStyle;

#pragma mark - Section Lifecycle

/**
 Called up front so the section can initialize state. The section will likely need to keep a reference to interface. This can be a weak reference.
 */
- (void)initializeWithPickerInterface:(id<DEPatchPickerSectionControllerPickerInterface>)interface;

/**
 Called to allow the section a chance to load the initial data needed to render the section
 */
- (void)reloadData:(DEPatchLibrary *)patchLibrary;

/**
 This should filter out any results that don't match query. Each section is responsible for its
 own query logic, however there's helpers in NSString+DSearch that can be reused here
 */
- (void)filterDataWithQuery:(NSString *)query;

/**
 The default behavior would be if this returns YES, but certain picker sections
 may have more complex UI and don't want to cancel insertion when clicking outside the picker popover.
 */
- (BOOL)shouldClosePickerWhenClickingOutside;

@end

NS_ASSUME_NONNULL_END
