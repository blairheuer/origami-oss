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

#import <Model/DEIdentifier.h>
#import <Model/DEPatchType.h>
#import <Model/DEPortModel.h>
#import <Utils/DDefines.h>

NS_ASSUME_NONNULL_BEGIN

D_FINAL_CLASS

@interface DEPortModelArraySearch : NSObject

+ (nullable DEPortModel *)findPortByIdentifier:(DEIdentifier)identifier inPorts:(NSArray<DEPortModel *> *)ports;

+ (nullable DEPortModel *)findPortByName:(NSString *)name inPorts:(NSArray<DEPortModel *> *)ports;

+ (nullable DEPortModel *)findPortByName:(NSString *)name
                                category:(NSString *)category
                                 inPorts:(NSArray<DEPortModel *> *)ports;

+ (nullable DEPortModel *)findPortByTag:(DEIdentifier)tag inPorts:(NSArray<DEPortModel *> *)ports;

+ (nullable DEPortModel *)findEnabledPortInPorts:(NSArray<DEPortModel *> *)ports forPatchType:(DEPatchType)patchType;

+ (nullable DEPortModel *)firstVisiblePort:(NSArray<DEPortModel *> *)ports;

+ (nullable DEPortModel *)valueInputPortForBindingPatchOrCombinerInPorts:(NSArray<DEPortModel *> *)ports
                                                               prototype:(NSString *)prototype;

+ (nullable DEPortModel *)startValueInputPortForBindingPatchOrCombiner:(NSArray<DEPortModel *> *)inputPorts
                                                             prototype:(NSString *)prototype;

+ (DEIdentifier)firstPortID:(NSArray<DEPortModel *> *)ports;

+ (DEPortModel *)firstPortWithTypeInfo:(DETypeInfo *)typeInfo inPorts:(NSArray<DEPortModel *> *)ports;

+ (NSArray<DEPortModel *> *)findPortsOfLayerType:(NSArray<DEPortModel *> *)ports;
+ (DEPortModel *)firstLayerTypePort:(NSArray<DEPortModel *> *)ports;

+ (DEPortModel *)bestPortForConnectionWithTypeInfo:(DETypeInfo *)typeInfo ports:(NSArray<DEPortModel *> *)ports;
+ (DEPortModel *)bestPortToPassthroughToOtherPort:(DEPortModel *)otherPort ports:(NSArray<DEPortModel *> *)ports;
+ (NSArray<DEPortModel *> *)visiblePortsFromPorts:(NSArray<DEPortModel *> *)ports;

D_INIT_AND_NEW_UNAVAILABLE

@end

NS_ASSUME_NONNULL_END
