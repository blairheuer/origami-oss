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

#import "DESystemPublishingWizardHeaderStepModel.h"

#import <DEReportObjC/DEReportObjC.h>
#import <ModelSupport/DEModelHash.h>

NS_ASSUME_NONNULL_BEGIN

@implementation DESystemPublishingWizardHeaderStepModel

- (instancetype)initWithTitle:(NSString *)title
                     subtitle:(NSString *)subtitle
                   stepStatus:(DEPublishingStepStatus)stepStatus
{
  DEReportMustFixIfNil(title, @"Expected `title` to be non-nil");
  DEReportMustFixIfNil(subtitle, @"Expected `subtitle` to be non-nil");
  self = [super init];
  if (self) {
    _title = [title copy];
    _subtitle = [subtitle copy];
    _stepStatus = stepStatus;
  }
  return self;
}

- (id)copyWithZone:(nullable NSZone *)zone
{
  return self;
}

- (BOOL)isEqual:(id)object
{
  if (self == object) {
    return YES;
  }
  if (![object isKindOfClass:[DESystemPublishingWizardHeaderStepModel class]]) {
    return NO;
  }
  DESystemPublishingWizardHeaderStepModel *other = object;
  return DEModelObjectsEqual(_title, other->_title) && DEModelObjectsEqual(_subtitle, other->_subtitle) &&
    _stepStatus == other->_stepStatus;
}

- (NSUInteger)hash
{
  NSUInteger hash = DEModelHashCombine(0, _title.hash);
  hash = DEModelHashCombine(hash, _subtitle.hash);
  return DEModelHashCombine(hash, _stepStatus);
}

- (NSString *)description
{
  return [NSString stringWithFormat:@"%@ - \n\t title: %@; \n\t subtitle: %@; \n\t stepStatus: %lu; \n",
                                    [super description],
                                    _title,
                                    _subtitle,
                                    static_cast<unsigned long>(_stepStatus)];
}

@end

NS_ASSUME_NONNULL_END
