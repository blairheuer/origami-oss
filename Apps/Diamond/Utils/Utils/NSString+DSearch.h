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

/**
 Contains helpers to perform searching on strings that are more complex than just "contains" or "prefix/suffix"
 */
@interface NSString (DSearch)

/**
 Provides a more robust way to search this string, including things like sanitizing unwanted spaces, sanitizing the input search term
 and uses a localized case insensitive search for the final result. If searchTerm contains spaces, then it will treat them as multiple search terms
 and each term needs to get a result for this method to return YES.
 @return YES if search term is found inside this string, otherwise NO
 */
- (BOOL)matchesSearchTerm:(NSString *)searchTerm;

/**
 Same logic as -matchesSearchTerm: but allows you to provide an array of strings to search, allowing for more complex search logic
 */
+ (BOOL)components:(NSArray<NSString *> *)components matchSearchTerm:(NSString *)searchTerm;

@end

NS_ASSUME_NONNULL_END
