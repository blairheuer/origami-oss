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

@class DEComponent;
@class DEComponentAndValues;
@class DEComponentInstance;

NS_ASSUME_NONNULL_BEGIN

@protocol DEMainLookup <NSObject>

/**
 This let's you find the Component Main for a given Component Instance.

 Note: This will eventually work with Builtin Instances too.
 */
- (nullable DEComponentAndValues *)componentAndValuesForInstance:(DEComponentInstance *)componentInstance;

/**
 It is inefficient to construct the DEComponentAndValues when we have alternative access
 to a static value map. Only pull the main component out in that case
 */
- (nullable DEComponent *)componentForInstance:(DEComponentInstance *)componentInstance;

@end

NS_ASSUME_NONNULL_END
