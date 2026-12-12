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

#import <EngineBridge/DEEngineValueObserverContext.h>
#import <ModelSupportTestSupport/DEModelContractTestSupport.h>

@interface DEEngineValueObserverContextTests : XCTestCase
@end

@implementation DEEngineValueObserverContextTests

- (DEEngineValueObserverContext *)context
{
  return [[DEEngineValueObserverContext alloc] initWithFullLoopPorts:[NSSet setWithObjects:@1, @2, nil]
                                                           loopIndex:3
                                                        instancePath:nil
                                                         evaluatorID:4
                                                         containerID:5];
}

- (void)testObserverContextContractCoversEveryProperty
{
  DEModelFactory factory = ^{
    return [self context];
  };
  NSDictionary<NSString *, id> *alternates = @{
    @"fullLoopPorts" : [NSSet setWithObject:@3],
    @"loopIndex" : @7,
    @"instancePath" : @"alternate-instance-path",
    @"evaluatorID" : @6,
    @"containerID" : @8,
  };

  NSArray<NSString *> *failures = DEModelContractFailures(DEEngineValueObserverContext.class, factory, alternates);
  XCTAssertEqual(failures.count, 0u, @"%@", failures);
}

@end
