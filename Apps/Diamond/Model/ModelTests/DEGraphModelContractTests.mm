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

#import <XCTest/XCTest.h>

#import <Model/DECascadingGlobalVariableState.h>
#import <Model/DEConnectionModel.h>
#import <Model/DEContainerGlobalVariableState.h>
#import <Model/DEGlobalBroadcasterToReceiversState.h>
#import <Model/DEGlobalVariableConnection.h>
#import <Model/DEGlobalVariableTarget.h>
#import <Model/DELayerPatchAssociationModel.h>
#import <Model/DELayerToPatchesState.h>
#import <Model/DEPortEditorData.h>
#import <Model/DEPortModel.h>
#import <Model/DEPortRankModel.h>
#import <Model/DETypeInfo+Factories.h>
#import <Model/DEValue.h>
#import <ModelSupportTestSupport/DEModelContractTestSupport.h>

@interface DEGraphModelContractTests : XCTestCase
@end

@implementation DEGraphModelContractTests

- (DEGlobalBroadcasterToReceiversState *)emptyBroadcasterState
{
  return [[DEGlobalBroadcasterToReceiversState alloc] initWithGlobalBroadcasterToProxyPorts:@{}
                                                            globalBroadcasterToAllReceivers:@{}];
}

- (DELayerPatchAssociationModel *)layerAssociation
{
  return [[DELayerPatchAssociationModel alloc] initWithIdentifier:1
                                                           portId:2
                                                             type:DELayerPatchAssociationTypeInteractions];
}

- (void)testCascadingGlobalVariableStateContractCoversEveryProperty
{
  DEModelFactory factory = ^{
    DEContainerGlobalVariableState *containerState =
      [[DEContainerGlobalVariableState alloc] initWithAvailableGlobalWirelessBroadcasters:@[]];
    return
      [[DECascadingGlobalVariableState alloc] initWithContainerGlobalVariableStates:@{@"container" : containerState}
                                                  globalBroadcasterToReceiversState:[self emptyBroadcasterState]];
  };
  id alternateProxyPorts = @{@"origin" : @[ @"receiver" ]};
  DEGlobalBroadcasterToReceiversState *alternateBroadcasterState =
    [[DEGlobalBroadcasterToReceiversState alloc] initWithGlobalBroadcasterToProxyPorts:alternateProxyPorts
                                                       globalBroadcasterToAllReceivers:@{}];
  NSDictionary<NSString *, id> *alternates = @{
    @"containerGlobalVariableStates" : @ {},
    @"globalBroadcasterToReceiversState" : alternateBroadcasterState,
  };

  NSArray<NSString *> *failures = DEModelContractFailures(DECascadingGlobalVariableState.class, factory, alternates);
  XCTAssertEqual(failures.count, 0u, @"%@", failures);
}

- (void)testConnectionModelContractCoversEveryProperty
{
  DEModelFactory factory = ^{
    return [[DEConnectionModel alloc] initWithFromPort:1 fromPatch:2 toPort:3 toPatch:4];
  };
  NSDictionary<NSString *, id> *alternates = @{
    @"fromPort" : @5,
    @"fromPatch" : @6,
    @"toPort" : @7,
    @"toPatch" : @8,
  };

  NSArray<NSString *> *failures = DEModelContractFailures(DEConnectionModel.class, factory, alternates);
  XCTAssertEqual(failures.count, 0u, @"%@", failures);
}

- (void)testContainerGlobalVariableStateContractCoversEveryProperty
{
  DEModelFactory factory = ^{
    return [[DEContainerGlobalVariableState alloc] initWithAvailableGlobalWirelessBroadcasters:@[]];
  };
  NSDictionary<NSString *, id> *alternates = @{
    @"availableGlobalWirelessBroadcasters" : @[ @"origin" ],
  };

  NSArray<NSString *> *failures = DEModelContractFailures(DEContainerGlobalVariableState.class, factory, alternates);
  XCTAssertEqual(failures.count, 0u, @"%@", failures);
}

- (void)testGlobalBroadcasterToReceiversStateContractCoversEveryProperty
{
  DEModelFactory factory = ^{
    return [self emptyBroadcasterState];
  };
  NSDictionary<NSString *, id> *alternates = @{
    @"globalBroadcasterToProxyPorts" : @ {@"proxy-origin" : @[ @"proxy-receiver" ]},
    @"globalBroadcasterToAllReceivers" : @ {@"origin" : @[ @"receiver" ]},
  };

  NSArray<NSString *> *failures =
    DEModelContractFailures(DEGlobalBroadcasterToReceiversState.class, factory, alternates);
  XCTAssertEqual(failures.count, 0u, @"%@", failures);
}

- (void)testGlobalVariableConnectionContractCoversEveryProperty
{
  DEModelFactory factory = ^{
    return [[DEGlobalVariableConnection alloc] initWithPatchName:@"patch"
                                                   patchTypeInfo:[DETypeInfo typeInfoWithType:DEValueType::FLOAT]];
  };
  NSDictionary<NSString *, id> *alternates = @{
    @"patchName" : @"other-patch",
    @"patchTypeInfo" : [DETypeInfo typeInfoWithType:DEValueType::STRING],
  };

  NSArray<NSString *> *failures = DEModelContractFailures(DEGlobalVariableConnection.class, factory, alternates);
  XCTAssertEqual(failures.count, 0u, @"%@", failures);
}

- (void)testGlobalVariableTargetContractCoversEveryProperty
{
  DEModelFactory factory = ^{
    return [[DEGlobalVariableTarget alloc] initWithPatchIdentifier:1 portIdentifier:2];
  };
  NSDictionary<NSString *, id> *alternates = @{
    @"patchIdentifier" : @3,
    @"portIdentifier" : @4,
  };

  NSArray<NSString *> *failures = DEModelContractFailures(DEGlobalVariableTarget.class, factory, alternates);
  XCTAssertEqual(failures.count, 0u, @"%@", failures);
}

- (void)testLayerPatchAssociationModelContractCoversEveryProperty
{
  DEModelFactory factory = ^{
    return [self layerAssociation];
  };
  NSDictionary<NSString *, id> *alternates = @{
    @"identifier" : @3,
    @"portId" : @4,
    @"type" : @(DELayerPatchAssociationTypeLayerOutputs),
  };

  NSArray<NSString *> *failures = DEModelContractFailures(DELayerPatchAssociationModel.class, factory, alternates);
  XCTAssertEqual(failures.count, 0u, @"%@", failures);
}

- (void)testLayerToPatchesStateContractCoversEveryProperty
{
  DEModelFactory factory = ^{
    return [[DELayerToPatchesState alloc] initWithAssociationModelsByLayerID:[DIdentifierDictionary new]
                                               invalidLayerAssociationModels:[NSSet set]];
  };
  DELayerPatchAssociationModel *association = [self layerAssociation];
  NSDictionary<NSString *, id> *alternates = @{
    @"associationModelsByLayerID" : [DIdentifierDictionary newWithSingleValue:[NSSet setWithObject:association]
                                                                forIdentifier:1],
    @"invalidLayerAssociationModels" : [NSSet setWithObject:association],
  };

  NSArray<NSString *> *failures = DEModelContractFailures(DELayerToPatchesState.class, factory, alternates);
  XCTAssertEqual(failures.count, 0u, @"%@", failures);
}

- (void)testPortModelContractCoversEveryProperty
{
  DETypeInfo *typeInfo = [DETypeInfo typeInfoWithType:DEValueType::FLOAT];
  DEValue *defaultValue = [DEValue valueWithFloat:1];
  DEPortEditorData *editorData = [DEPortEditorData defaultEditorData];
  DEModelFactory factory = ^{
    return [[DEPortModel alloc] initWithName:@"port"
                                  identifier:1
                                         tag:2
                                    typeInfo:typeInfo
                                defaultValue:defaultValue
                                  editorData:editorData
                                loopBehavior:DEPortLoopBehavior::Default
                               virtualPortID:3];
  };
  NSDictionary<NSString *, id> *alternates = @{
    @"name" : @"other-port",
    @"identifier" : @4,
    @"tag" : @5,
    @"typeInfo" : [DETypeInfo typeInfoWithType:DEValueType::STRING],
    @"defaultValue" : [DEValue valueWithFloat:2],
    @"editorData" : [DEPortEditorData hidePort],
    @"loopBehavior" :
      [NSNumber numberWithUnsignedChar:static_cast<unsigned char>(DEPortLoopBehavior::InputPassthrough)],
    @"virtualPortID" : @6,
  };

  NSArray<NSString *> *failures = DEModelContractFailures(DEPortModel.class, factory, alternates);
  XCTAssertEqual(failures.count, 0u, @"%@", failures);
}

- (void)testPortRankModelContractCoversEveryProperty
{
  DEModelFactory factory = ^{
    return [[DEPortRankModel alloc] initWithPatchIdentifier:1 patchPosition:CGPointMake(2, 3) portIndex:4];
  };
  CGPoint alternatePosition = CGPointMake(6, 7);
  NSDictionary<NSString *, id> *alternates = @{
    @"patchIdentifier" : @5,
    @"patchPosition" : [NSValue valueWithBytes:&alternatePosition objCType:@encode(CGPoint)],
    @"portIndex" : @8,
  };

  NSArray<NSString *> *failures = DEModelContractFailures(DEPortRankModel.class, factory, alternates);
  XCTAssertEqual(failures.count, 0u, @"%@", failures);
}

@end
