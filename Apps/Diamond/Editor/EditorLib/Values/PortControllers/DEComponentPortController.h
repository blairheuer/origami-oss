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

/**
 This is an abstract protocol for a potential extra controller object that is passed in when port value components
 are created. This basically allows us to reuse the same component with different logic without subclassing (which breaks
 component controllers)
 */
@protocol DEComponentPortController <NSObject>

// To prevent scope collisions will we use this as well as the component class for the component scope
// This should be unique for each port controller as we're reusing the same component over and over
- (NSString *)identifier;

@end
