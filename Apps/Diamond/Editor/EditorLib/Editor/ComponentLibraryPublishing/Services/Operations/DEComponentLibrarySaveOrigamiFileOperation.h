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

#import <Cocoa/Cocoa.h>
#import <ComponentLibraryPipeline/DEComponentLibraryOperation.h>
#import <Utils/DDefines.h>

NS_ASSUME_NONNULL_BEGIN

@interface DEComponentLibrarySaveOrigamiFileOperation : DEComponentLibraryOperation
D_INIT_AND_NEW_UNAVAILABLE
- (instancetype)initWithDocument:(NSDocument *)document NS_DESIGNATED_INITIALIZER;
@end

NS_ASSUME_NONNULL_END
