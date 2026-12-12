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

#import <PatchLibraryCore/DEPatchLibrarySourceType.h>

extern NSString *const DEPatchLibraryLocalComponentSourceName;
extern NSString *const DEPatchLibraryUserComponentSourceName;

@interface DEPatchLibrarySource : NSObject <NSCopying>

+ (instancetype)sourceWithName:(NSString *)localizedName
                       baseURL:(NSURL *)baseURL
                    sourceType:(DEPatchLibrarySourceType)type;

@property (nonatomic, copy) NSString *localizedName;
@property (nonatomic) NSURL *baseURL;
@property (nonatomic, assign) DEPatchLibrarySourceType type;

- (BOOL)canDeleteSource;

- (BOOL)isEqualToSource:(DEPatchLibrarySource *)source;

@end
