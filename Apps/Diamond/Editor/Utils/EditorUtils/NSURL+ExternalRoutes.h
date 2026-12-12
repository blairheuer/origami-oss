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

NS_ASSUME_NONNULL_BEGIN

/* Helper category to abstract various external URLs we link to in the editor */
@interface NSURL (ExternalRoutes)

// URL for Origami Studio Beginner Support
+ (NSURL *)supportGroupURL;

// URL for Origami Studio Feedback Group
+ (NSURL *)samplesURL;

// Help URL for component creation
+ (nullable NSURL *)componentCreationHelpButtonURL;

// URL to the origami.design website with path.
+ (nullable NSURL *)websiteURL:(NSString *)path;

// URL to the origami.design website documentation.
+ (nullable NSURL *)websiteDocumentationURL;

// URL to the origami.design website documentation for a patch.
+ (nullable NSURL *)websitePatchDocumentationURL:(NSString *)patchPrototype;

// Checks if the URL is considered safe to open
- (BOOL)URLHostIsAllowlisted;

@end

NS_ASSUME_NONNULL_END
