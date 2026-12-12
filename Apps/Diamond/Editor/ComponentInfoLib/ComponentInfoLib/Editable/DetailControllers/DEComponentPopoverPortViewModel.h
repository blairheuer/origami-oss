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
#import <Utils/DDefines.h>
#import <ViewUtils/DEFormPortTagDropdownField.h>

@class DEEditableComponentWrapper;
@class DEPortModel;
@class DETypeInfo;
@class DEValue;

struct DEPortViewModelTypeInfo {
  NSString *selectedTypeString;
  NSArray<NSString *> *sortedTypeNames;
  NSDictionary<NSString *, DETypeInfo *> *typeInfoByTypeName;
};

NS_ASSUME_NONNULL_BEGIN

/**
 Helper model to abstract some properties for the view at runtime
 */
@interface DEComponentPopoverPortViewModel : NSObject

D_INIT_AND_NEW_UNAVAILABLE

- (instancetype)initWithPort:(DEPortModel *)port
                     isInput:(BOOL)isInput
           editableComponent:(DEEditableComponentWrapper *)component NS_DESIGNATED_INITIALIZER;

- (instancetype)modelWithUpdatedPort:(DEPortModel *)port isInput:(BOOL)isInput;

/**
 This can be queried to get the available types for a port as well as what type this port currently is
 */
@property (nonatomic, readonly) DEPortViewModelTypeInfo typeInfo;

/**
 Convenience method to find the type info that matches the display name.
 Returns nil if the name passed in doesn't match any type info
 */
- (nullable DETypeInfo *)typeInfoForDisplayName:(NSString *)displayName;

/**
 Convenience getter for looking up the category in the editor data
 */
@property (nullable, nonatomic, readonly) NSString *category;

/**
 Convenience getter for looking up the description in the editor data
 */
@property (nullable, nonatomic, readonly) NSString *about;

/**
 Convenience getter for looking up the port type
 */
@property (nullable, nonatomic, readonly) DETypeInfo *portType;

/**
 Query this to know if this port type has a custom UI (e.g. for Enums) or if it will show standard inspector
 controls
 */
@property (nonatomic, assign) BOOL hasCustomEditorForType;

/**
 This can be used to work out what controls to show for the given type.
 If a type needs a custom editor then a new matching block should be added here
 so we can handle that case upstream

 @param enumType Matches an enum type editor
 @param defaultType Matches a standard inspector field type editor
 */
- (void)matchEnumType:(void (^)(NSArray<NSString *> *enumOptions, BOOL readOnlyOptions))enumType
          defaultType:(void (^)(DEPortModel *port, DETypeInfo *typeInfo, DEValue *defaultValue))defaultType;

/**
 This can be passed to the port tag form dropdown to disable already used tags
 */
@property (nonatomic, readonly, copy) DEPortTagUsage (^tagEnabledFilter)(DEIdentifier tag);

/**
 Properties to determine whether to show certain features.
 */
@property (nonatomic, readonly, assign) BOOL shouldShowCategory;
@property (nonatomic, readonly, assign) BOOL shouldShowDesciption;
@property (nonatomic, readonly, assign) BOOL shouldShowLoopBehavior;

@end

NS_ASSUME_NONNULL_END
