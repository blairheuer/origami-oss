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

#import <Utils/DDefines.h>

@protocol DEHelpLinksProvider;

NS_ASSUME_NONNULL_BEGIN

/// The help links available to the editor: Meta-internal links in Internal builds, none otherwise.
@interface DEHelpLinks : NSObject

D_INIT_AND_NEW_UNAVAILABLE

/// Nil when there are no internal links; callers then use the public links.
@property (class, nullable, nonatomic, readonly) id<DEHelpLinksProvider> provider;

/// Called once by the installer at launch.
+ (void)registerProvider:(id<DEHelpLinksProvider>)provider;

@end

NS_ASSUME_NONNULL_END
