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

@interface NSString (DUniqueString)

// Will create a name using the prefix and a number and make sure it doesn't already exist in the nameList array
// e.g. [NSString uniqueNameForPrefix:@"Artboard" currentNames:@[@"Artboard 1"]]; might return something like "Artboard 2"

/**
 Convenience method for uniqueNameForPrefix:currentNames:allowCopies where allowCopies is false by default

 @param prefix The current string that you want to validate
 @param nameList An array of existing strings that you don't want duplicates of
 @return A new string which may == prefix, or may have some suffix to ensure it's unique
 */
+ (instancetype)uniqueNameForPrefix:(NSString *)prefix currentNames:(NSArray<NSString *> *)nameList;

/**
 This method can generate a unique string given an array of existing matches.
 For example, if you pass "Artboard" for prefix and there is "Artboard" already it will return
 something like "Artboard 2". The behavior of this method can change, but you should rely on the results
 to keep strings/names unique. If allowCopies flag is true, this method will add a " Copy" suffix for the
 first copy; in the "Artboard" example, first where currentNames has not "Artboard" yet, the result will be
 "Artboard Copy", if "Artboard Copy" is already present the result will be "Artboard Copy 2".
 Note: This method will use `uniqueNameForPrefix:appendingSuffix:` method listed below if `allowCopies` is true, the
 difference is this method will take the nameList in consideration to not allow duplicates as a result.

 @param prefix The current string that you want to validate
 @param nameList An array of existing strings that you don't want duplicates of
 @param allowCopies a flag telling if an initial " Copy" suffix will be added to the first duplication
 @return A new string which may == prefix, or may have some suffix to ensure it's unique
 */
+ (instancetype)uniqueNameForPrefix:(NSString *)prefix
                       currentNames:(NSArray<NSString *> *)nameList
                        allowCopies:(BOOL)allowCopies;

/**
 Will create a new name appending a suffix at the end. If the name aready cotains the suffix at the end it will append
 an integer starting in 2. If there is already a counter suffix it will incremment its value.

 @param prefix The current string that you want to validate
 @param suffix The suffix to append at the end. Example: @"Copy"
 */
+ (instancetype)uniqueNameForPrefix:(NSString *)prefix appendingSuffix:(NSString *)suffix;
NS_ASSUME_NONNULL_END
@end
