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

#import <Model/DEBuiltinMainLookup.h>

@class DEBuiltin;

/*
 This just loads the builtins in a shared place. They are loaded in the initializer so they are always available.

 Note that this *DOES NOT* include the standard components which are implemented as components, such as Long Press, Circle Layer, Double Tap,
 Drag, etc. From the user's perspective those are builtin but they are implemented as DEExternalComponent with the DEPatchLibrarySource
 that corresponds to builtins.

 For a more full-featured patch library API see DEPatchLibrary. All of the builtins loaded here are available there.
 */
@interface DEBuiltinLibrary : NSObject <DEBuiltinMainLookup>

+ (instancetype)sharedLibrary;

@property (nonatomic, readonly) NSArray<DEBuiltin *> *builtinMains;

@end
