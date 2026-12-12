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

#import "DEWelcomeWindowTemplatesVM.h"

#import <EditorRemodel/DEWelcomeWindowItem.h>
#import <WelcomeWindowCore/DEWelcomeWindowAnalytics.h>

NS_ASSUME_NONNULL_BEGIN

@implementation DEWelcomeWindowTemplatesVM

- (void)processItemSelection:(DEWelcomeWindowItem *)item
{
  [item
    matchTemplate:^(DEWelcomeWindowTemplateModel *_Nonnull model) {
      if (NSURL *templateURL = [[NSBundle mainBundle] URLForResource:model.content
                                                       withExtension:@"origami"
                                                        subdirectory:model.subdir]) {
        [DEWelcomeWindowAnalytics trackWelcomeWindowSelect:model.title
                                                 libraryID:nil
                                                       url:nil
                                                 onSection:DEWelcomeWindowAnalyticsSectionPatterns];
        [_delegate selectedTemplateURL:templateURL];
      }
    }
        component:nil];
}

- (void)setCurrentFilter:(NSUInteger)currentFilter
{
  [super setCurrentFilter:currentFilter];
  [DEWelcomeWindowAnalytics trackWelcomeWindowFilter:self.filters[self.currentFilter]
                                           onSection:DEWelcomeWindowAnalyticsSectionPatterns];
}

- (CGSize)imageSize
{
  return {156., 279.};
}

- (BOOL)shouldAnimateFiltering
{
  return YES;
}

@end

NS_ASSUME_NONNULL_END
