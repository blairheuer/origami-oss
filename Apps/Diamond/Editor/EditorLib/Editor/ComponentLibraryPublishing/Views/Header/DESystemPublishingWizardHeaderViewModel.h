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

#import <ComponentLibraryPublishingModel/DESystemPublishingWizardHeaderStepModel.h>
#import <Utils/DDefines.h>

NS_ASSUME_NONNULL_BEGIN

/**
 * @abstract Represents the sate of the header view
 *
 * @abstract Handles the data source for the Publishing Wizard header view.
 */
@interface DESystemPublishingWizardHeaderViewModel : NSObject

D_INIT_AND_NEW_UNAVAILABLE

- (instancetype)initWithModels:(NSArray<DESystemPublishingWizardHeaderStepModel *> *)models NS_DESIGNATED_INITIALIZER;

- (NSArray<DESystemPublishingWizardHeaderStepModel *> *)dataModels;

- (nullable DESystemPublishingWizardHeaderStepModel *)modelAtIndex:(NSUInteger)index;

- (void)updateModel:(DESystemPublishingWizardHeaderStepModel *)updatedModel atIndex:(NSUInteger)index;

@end

NS_ASSUME_NONNULL_END
