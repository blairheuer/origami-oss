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

@class DEEditorViewController;
@class DEShareController;

NS_ASSUME_NONNULL_BEGIN

@interface DEShareServiceController : NSObject

D_INIT_AND_NEW_UNAVAILABLE

// NOTE: Referencing this so we have access to the progress indicator; may want to combine these controllers.
@property (nullable, nonatomic, weak) DEShareController *shareController;

- (instancetype)initWithEditorController:(DEEditorViewController *)editorController;

- (void)chooseFromSharingServicePicker:(id)sender;

- (void)pixelcloudSharingServiceChosen;

/// Writes a zipped copy of the document. `completion` is called on the main queue with the copy, or with nil after
/// the error is shown to the user.
- (void)prepareCompositionWithCompletion:(void (^)(NSURL *_Nullable compositionURL))completion;

@end

NS_ASSUME_NONNULL_END
