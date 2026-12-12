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

#import "DESystemPublishingWizardHeaderStepModelBuilder.h"

#import <ComponentLibraryPublishingModel/DESystemPublishingWizardHeaderStepModel.h>
#import <DEReportObjC/DEReportObjC.h>

NS_ASSUME_NONNULL_BEGIN

@implementation DESystemPublishingWizardHeaderStepModelBuilder {
  NSString *_title;
  NSString *_subtitle;
  DEPublishingStepStatus _stepStatus;
}

+ (instancetype)systemPublishingWizardHeaderStepModelFromExistingSystemPublishingWizardHeaderStepModel:
  (DESystemPublishingWizardHeaderStepModel *)existingSystemPublishingWizardHeaderStepModel
{
  DEReportMustFixIfNil(existingSystemPublishingWizardHeaderStepModel,
                       @"Expected `existingSystemPublishingWizardHeaderStepModel` to be non-nil");
  DESystemPublishingWizardHeaderStepModelBuilder *builder =
    [[self alloc] initWithTitle:existingSystemPublishingWizardHeaderStepModel.title
                       subtitle:existingSystemPublishingWizardHeaderStepModel.subtitle];
  builder->_stepStatus = existingSystemPublishingWizardHeaderStepModel.stepStatus;
  return builder;
}

- (instancetype)initWithTitle:(NSString *)title subtitle:(NSString *)subtitle
{
  DEReportMustFixIfNil(title, @"Expected `title` to be non-nil");
  DEReportMustFixIfNil(subtitle, @"Expected `subtitle` to be non-nil");
  self = [super init];
  if (self) {
    _title = [title copy];
    _subtitle = [subtitle copy];
  }
  return self;
}

- (DESystemPublishingWizardHeaderStepModel *)build
{
  return [[DESystemPublishingWizardHeaderStepModel alloc] initWithTitle:_title
                                                               subtitle:_subtitle
                                                             stepStatus:_stepStatus];
}

- (instancetype)withTitle:(NSString *)title
{
  DEReportMustFixIfNil(title, @"Expected `title` to be non-nil");
  _title = [title copy];
  return self;
}

- (instancetype)withSubtitle:(NSString *)subtitle
{
  DEReportMustFixIfNil(subtitle, @"Expected `subtitle` to be non-nil");
  _subtitle = [subtitle copy];
  return self;
}

- (instancetype)withStepStatus:(DEPublishingStepStatus)stepStatus
{
  _stepStatus = stepStatus;
  return self;
}

@end

NS_ASSUME_NONNULL_END
