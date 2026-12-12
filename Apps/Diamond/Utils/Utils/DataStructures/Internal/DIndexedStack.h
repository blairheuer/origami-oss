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

NS_ASSUME_NONNULL_BEGIN

/*
 This object is a traditional Stack with a twist.
 As this object also stores along the stack an index value that would be used to retrieve an index path
 representing the route of an array of children from one node in the tree to another.

 It also provides some convenience methods like "contains" to tell if an element is present in the stack.
 the advantage is this method is constant time unlike a traditional linear lookup time.

 The initial purpose of this structure is to traverse a tree to find some element and return the path of said object.
*/

D_FINAL_CLASS
@interface DIndexedStack<__covariant T> : NSObject

/// Insert an object on the top of the stack and keeps a reference to an index.
- (void)push:(T)item withIndex:(NSUInteger)index;

/// Returns true if the stack is empty.
- (BOOL)empty;

/// Removes the top element on the stack.
- (nullable T)pop;

/// Returns an Index Path structure of all the elements in the stack.
- (NSIndexPath *)indexPath;

/// Returns a Boolean value that indicates whether a given object is present in the stack.
/// This lookup is constant time.
- (BOOL)contains:(T)item;

@end

NS_ASSUME_NONNULL_END
