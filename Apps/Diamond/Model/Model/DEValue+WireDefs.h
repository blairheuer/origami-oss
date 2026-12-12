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

#import <Model/DEValue.h>
#import <diamond/foundation/type_info.h>
#import <diamond/foundation/types.h>
#import <diamond/foundation/value.h>

@class DETypeInfo;

namespace diamond {
extern DETypeInfo *DETypeInfoFromWireTypeInfo(engine::TypeInfo typeInfo);
extern engine::TypeInfo wireTypeInfoFromDETypeInfo(DETypeInfo *typeInfo);
} // diamond

@interface DEValue (WireDefs)

/// Create instance from wire Value.
/// NOTE: This is now the same as valueWithEngineValue: and will be removed.
+ (instancetype)valueWithWireValue:(diamond::engine::Value)value;

/// Return the wire Value for this DEValue.
/// NOTE: This is now the same as engineValue and will be removed.
- (const diamond::engine::Value &)wireValue;

@end
