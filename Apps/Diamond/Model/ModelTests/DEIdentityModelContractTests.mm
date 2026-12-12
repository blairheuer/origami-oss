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

#import <Model/DELayer.h>
#import <Model/DETypeInfo+Factories.h>
#import <Model/DEWirelessReceiver.h>
#import <ModelSupportTestSupport/DEModelContractTestSupport.h>

@interface DEIdentityModelContractTests : XCTestCase
@end

@implementation DEIdentityModelContractTests

- (void)testLayerContractCoversEveryProperty
{
  DEModelFactory factory = ^{
    DELayer *sublayer = [[DELayer alloc] initWithIdentifier:2 sublayers:@[] maskedLayers:@[]];
    DELayer *maskedLayer = [[DELayer alloc] initWithIdentifier:3 sublayers:@[] maskedLayers:@[]];
    return [[DELayer alloc] initWithIdentifier:1 sublayers:@[ sublayer ] maskedLayers:@[ maskedLayer ]];
  };
  NSDictionary<NSString *, id> *alternates = @{
    @"identifier" : @4,
    @"sublayers" : @[],
    @"maskedLayers" : @[],
  };

  NSArray<NSString *> *failures = DEModelContractFailures(DELayer.class, factory, alternates);
  XCTAssertEqual(failures.count, 0u, @"%@", failures);
}

- (void)testWirelessReceiverContractCoversEveryProperty
{
  DETypeInfo *typeInfo = [DETypeInfo typeInfoWithType:DEValueType::FLOAT];
  DEModelFactory factory = ^{
    return [[DEWirelessReceiver alloc] initWithReceiverName:@"receiver"
                                           receiverTypeInfo:typeInfo
                                            receiverPatchID:1
                                             receiverPortID:2
                                                  container:@"container"];
  };
  NSDictionary<NSString *, id> *alternates = @{
    @"receiverName" : @"other-receiver",
    @"receiverTypeInfo" : [DETypeInfo typeInfoWithType:DEValueType::STRING],
    @"receiverPatchID" : @3,
    @"receiverPortID" : @4,
    @"container" : @"other-container",
  };

  NSArray<NSString *> *failures = DEModelContractFailures(DEWirelessReceiver.class, factory, alternates);
  XCTAssertEqual(failures.count, 0u, @"%@", failures);
}

@end
