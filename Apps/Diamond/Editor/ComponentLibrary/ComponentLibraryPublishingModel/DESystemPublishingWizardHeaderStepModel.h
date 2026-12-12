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

#import <ComponentLibraryPublishingModel/DEPublishingStepStatus.h>
#import <Utils/DDefines.h>

NS_ASSUME_NONNULL_BEGIN

/**
 * Represents the state of a single step in the Component Publishing Wizard's header view
 */
D_FINAL_CLASS
NS_SWIFT_SENDABLE
@interface DESystemPublishingWizardHeaderStepModel : NSObject <NSCopying>

@property (nonatomic, readonly, copy) NSString *title;
@property (nonatomic, readonly, copy) NSString *subtitle;
@property (nonatomic, readonly) DEPublishingStepStatus stepStatus;

D_INIT_AND_NEW_UNAVAILABLE

- (instancetype)initWithTitle:(NSString *)title
                     subtitle:(NSString *)subtitle
                   stepStatus:(DEPublishingStepStatus)stepStatus NS_DESIGNATED_INITIALIZER NS_SWIFT_NONISOLATED;

@end

NS_ASSUME_NONNULL_END
