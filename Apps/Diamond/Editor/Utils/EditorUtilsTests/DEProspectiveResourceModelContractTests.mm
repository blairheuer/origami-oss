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

#import <EditorUtils/DEProspectiveResource.h>
#import <ModelSupportTestSupport/DEModelContractTestSupport.h>

@interface DEProspectiveResourceModelContractTests : XCTestCase
@end

@implementation DEProspectiveResourceModelContractTests

- (void)testContractCoversEveryProperty
{
  DEModelFactory factory = ^{
    NSData *data = [@"image-data" dataUsingEncoding:NSUTF8StringEncoding];
    DEProspectiveResource *resource = [DEProspectiveResource imageResourceWithData:data
                                                                          fileName:@"image.png"
                                                                       originScale:1];
    [resource setValue:@1 forKey:@"opaque"];
    return resource;
  };
  NSArray<NSString *> *failures = DEModelContractFailures(DEProspectiveResource.class, factory, @{
    @"opaque" : @2,
    @"type" : @(DEResourceTypeVideo),
    @"source" : @(DEProspectiveResourceSourceURL),
    @"liveResource" : @YES,
    @"originScale" : @2,
    @"URL" : [NSURL fileURLWithPath:@"/other.png"],
    @"data" : [@"other-image-data" dataUsingEncoding:NSUTF8StringEncoding],
  });
  XCTAssertEqual(failures.count, 0u, @"%@", failures);
}

@end
