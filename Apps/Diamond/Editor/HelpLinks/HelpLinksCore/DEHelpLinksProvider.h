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

@class DEHelpLink;

NS_ASSUME_NONNULL_BEGIN

/// The internal links that replace or extend the editor's public help links.
@protocol DEHelpLinksProvider <NSObject>

/// The Docs menu's "Support Group"; nil keeps the public group.
@property (nullable, nonatomic, readonly, copy) NSURL *supportGroupURL;
/// Extra Docs menu items, after "Support Group".
@property (nonatomic, readonly, copy) NSArray<DEHelpLink *> *helpMenuLinks;
/// Extra About window links, after "Privacy Policy".
@property (nonatomic, readonly, copy) NSArray<DEHelpLink *> *aboutWindowLinks;
/// The component upgrade alert's "Learn More"; nil keeps the public post.
@property (nullable, nonatomic, readonly, copy) NSURL *componentUpgradeLearnMoreURL;
/// The deprecated System Maker alert's "Previous Studio Versions"; nil keeps the public releases page.
@property (nullable, nonatomic, readonly, copy) NSURL *previousReleasesURL;

@end

NS_ASSUME_NONNULL_END
