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

#import "DESystemPublishingStepViewController.h"

#import <DEReportObjC/DEReportObjC.h>
#import <DYLayout/DYLayout.h>
#import <EditorLib/DESystemPublishingWizardConstants.h>
#import <EditorUtils/NSBundle+ImageLoading.h>
#import <Utils/DSetterDefines.h>

static NSString *const kDEIconDefaultImageName = @"icon_component_bordered";
static NSString *const kDEThumbnailDefaultImageName = @"welcome_window_component_placeholder";
static NSString *const kDEFilePNGExtension = @"png";

@implementation DESystemPublishingStepViewController

- (instancetype)initWithDelegate:(id<DESystemPublishingWizardStepDelegate>)delegate
{
  self = [super initWithNibName:nil bundle:nil];
  if (!self) {
    return nil;
  }
  _delegate = delegate;
  self.title = @"";
  return self;
}

- (void)viewDidLoad
{
  [super viewDidLoad];
}

- (NSString *)stepTitle
{
  return self.title;
}

- (NSString *)stepSubtitle
{
  // To be implemented by subclass.
  return @"";
}

- (NSString *)stepSubtitleCompleted
{
  // To be implemented by subclass.
  return @"";
}

- (NSPageControllerObjectIdentifier)uniqueStepIdentifier
{
  // This will return the name of the subclass for each step
  return NSStringFromClass(self.class);
}

- (DEComponentPublishingSystemInfoModel *)formatContentAndMergeDetailsFromThisStepIntoSystemInfoModel:
  (DEComponentPublishingSystemInfoModel *)model
{
  // To be implemented by subclass.
  DEReportMustFix(@"This must be implemented by the subclass");
  return nil;
}

- (BOOL)hasValidContent
{
  // To be implemented by subclass.
  DEReportMustFix(@"This must be implemented by the subclass");
  return NO;
}

- (void)logAnalyticsOnContinue
{
  // To be implemented by subclass.
  DEReportMustFix(@"This must be implemented by the subclass");
}

@end
