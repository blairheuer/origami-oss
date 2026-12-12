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

#import <Model/DIdentifierMutableDictionary.h>

NS_ASSUME_NONNULL_BEGIN

@interface DIdentifierDictionary (Private)

/*
 Used for tests of copy-on-write. Indicates whether this dictionary is sharing storage with any other dictionary.
 */
- (BOOL)_hasSharedStorage;

@end

#pragma mark - DIdentifierMutableDictionary

@interface DIdentifierMutableDictionary (Private)

/*
 Used for tests of copy-on-write. Indicates whether this dictionary is sharing storage with any other dictionary.
 */
- (BOOL)_hasSharedStorage;

/*
 Used for tests of copy-on-write. Indicates whether this instance ever needed to copy its storage before a mutation because it was shared.
 */
- (BOOL)_hasEverCopiedStorage;

@end

NS_ASSUME_NONNULL_END
