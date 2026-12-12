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

#import <EditorLib/DEPatchPickerSectionSelectionState.h>

@class DEPatchPickerItemGroupModel;
@class DEPatchPickerItemModel;

NS_ASSUME_NONNULL_BEGIN

/**
 If the patch picker section doesn't want to provide a custom UI, then it should also conform to this protocol
 so that it can provide item models that we know how to render in our default picker UI.
 TODO: This currently isn't supported as the work is focusing on implementing custom UI sections first.
 */
@protocol DEPatchPickerSectionControllerProvidesItems <NSObject>

@property (nonatomic, readonly, strong) NSArray<DEPatchPickerItemGroupModel *> *sectionItemGroups;

// TODO(Stack): This needs a real model, but stubbing out for now
/**
 Should return a selection state model. We return a new model here since not all sections will use DEPatchPickerItemModel.
 This model will usually be passed directly into a DEPatchInsertionController, and the controller should know the specific subclass
 it's expecting, since the root model is lightweight and designed to be extended.
 */
- (id<DEPatchPickerSectionSelectionState>)selectionStateModelForSelectedItem:(DEPatchPickerItemModel *)item;

@end

NS_ASSUME_NONNULL_END
