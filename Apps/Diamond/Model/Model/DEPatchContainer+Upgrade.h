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

#import <Model/DEPatchModel.h>
#import <Model/DEPortValueReader.h>

@class DEComponentUpgradeResult;

@protocol DEMainLookup;

@interface DEPatchContainer (Upgrade)

/**
 Upgrades a Component Instance in this Patch Container from one Main to Another.

 @param instance the instance, contained inside this container, to upgrade
 @param oldComponent the main Component of the instance
 @param newComponent the desired main Component for the instance
 @param portMappingFromOldToNew an IdentifierMap that can map from oldComponentMain ports to newComponentMain ports
 @param portValueReader the means to read values from the instance to migrated them to the new one

 Note: This method only supports Component Instances for now but we should add support for Builtin Instances when needed.
 */
- (DEComponentUpgradeResult *)upgradeComponentInstance:(DEComponentInstance *)instance
                                              fromMain:(id<DEPatchMain>)oldComponent
                                                toMain:(id<DEPatchMain>)newComponent
                       portMappingFromOldMainToNewMain:(DEIdentifierMap)portMappingFromOldMainToNewMain
                                       portValueReader:(id<DEStaticPortValueReader>)portValueReader;

/**
Upgrades the given component instances to newComponent

@see upgradeComponentInstance:
*/
- (DEComponentUpgradeResult *)upgradeComponentInstances:(NSArray<DEPatchInstance *> *)instances
                                               fromMain:(id<DEPatchMain>)oldComponent
                                                 toMain:(id<DEPatchMain>)newComponent
                        portMappingFromOldMainToNewMain:(DEIdentifierMap)portMappingFromOldMainToNewMain
                                        portValueReader:(id<DEStaticPortValueReader>)portValueReader;

/**
 Upgrades all the component instances of the given oldComponent to newComponent

 @see upgradeComponentInstance:
 */
- (DEComponentUpgradeResult *)upgradeAllComponentInstancesOfMain:(id<DEPatchMain>)oldComponent
                                                          toMain:(id<DEPatchMain>)newComponent
                                 portMappingFromOldMainToNewMain:(DEIdentifierMap)portMappingFromOldMainToNewMain
                                                 portValueReader:(id<DEStaticPortValueReader>)portValueReader;
@end

@interface DEComponentAndValues (Upgrade)

- (instancetype)upgradeAllComponentInstancesOfMain:(id<DEPatchMain>)oldComponent
                                            toMain:(id<DEPatchMain>)newComponent
                   portMappingFromOldMainToNewMain:(DEIdentifierMap)portMappingFromOldMainToNewMain
                                        mainLookup:(id<DEMainLookup>)mainLookup;

@end
