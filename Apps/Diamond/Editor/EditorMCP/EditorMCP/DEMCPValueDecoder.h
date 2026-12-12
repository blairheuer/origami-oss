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

#import <EditorMCP/DEMCPEditResult.h>
#import <Utils/DDefines.h>

@class DEModelController;
@class DEPatchContainer;
@class DEPortModel;
@class DEValue;

NS_ASSUME_NONNULL_BEGIN

/**
 The inverse of `DEMCPValueEncoder`: a value written in the read format (`Docs/plans/OrigamiMCPReadFormat.md`, Values &
 types) for a port, as the port's type stores it. Multi-component values may be partial (`{ "Y": 40 }`): the components
 left out keep their current value. Colors also take `"#RRGGBB"` / `"#RRGGBBAA"`. Layer references name a layer of the
 container, resources a resource handle read shows or `$name` for one this call added (`addResource`). Runtime-only types (Pulse, Layer Effects, Raw Data, Connection, Photo
 Library Asset) and Text Attributes have no value to write.
 */
D_FINAL_CLASS
@interface DEMCPValueDecoder : NSObject

D_INIT_AND_NEW_UNAVAILABLE

/// `resourceNames`: the values of resources added in this call, by their `as` name, which `{ "resource": "$name" }` uses.
- (instancetype)initWithContainer:(DEPatchContainer *)container
                  modelController:(DEModelController *)modelController
                    resourceNames:(NSDictionary<NSString *, DEValue *> *)resourceNames NS_DESIGNATED_INITIALIZER;

/// The value `json` writes to `port`, starting from `currentValue` for the components it leaves out.
- (DEMCPEditResult<DEValue *> *)valueForJSON:(id)json port:(DEPortModel *)port currentValue:(DEValue *)currentValue;

/// The component labels of a multi-component port (`X`/`Y`, `W`/`H`, `T`/`R`/`B`/`L`, …), empty for other ports.
- (NSArray<NSString *> *)componentLabelsOfPort:(DEPortModel *)port;

@end

NS_ASSUME_NONNULL_END
