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

#import <Model/DEColorKitModel+JSON.h>
#import <Model/DEColorStyleModel+JSON.h>
#import <Model/DEColorUsageStyle.h>
#import <Utils/NSArray+DAdditions.h>
#import <Utils/NSDictionary+DAdditions.h>

#import "DEColorKitTestUtils.h"

@interface DEColorKitModelTests : XCTestCase

@end

@implementation DEColorKitModelTests

- (void)testColorStyleDictionaryRepresentation
{
  NSDictionary<NSString *, id> *dict = @{
    @"name" : @"FB Blue 70",
    @"hex" : @"#0000ff",
    @"alpha" : @0.7f,
  };
  DEColorStyleModel *resultModel = [DEColorStyleModel fromJSONDictionaryRepresentation:dict
                                                                        withIdentifier:@"fds.color.core.ui.fbBlue.70"];
  DEColorStyleModel *expectedModel = [[DEColorStyleModel alloc] initWithIdentifier:@"fds.color.core.ui.fbBlue.70"
                                                                             title:@"FB Blue 70"
                                                                               hex:@"#0000ff"
                                                                          redColor:0
                                                                        greenColor:0
                                                                         blueColor:1
                                                                             alpha:0.7f];

  // Test converting from dict to color style
  XCTAssertEqualObjects(expectedModel, resultModel);

  // Test converting style back to dict
  XCTAssertEqualObjects(dict, resultModel.dictionaryRepresentation);
}

- (void)testColorKitFromDictionaryRepresentation
{
  NSDictionary<NSString *, id> *dictionary = @{
    @"version" : @1,
    @"colors" : @ {
      @"fds.color.core.ui.fbBlue.70" : @ {
        @"name" : @"FB Blue 70",
        @"hex" : @"#0000ff",
        @"alpha" : @0.7f,
      },
      @"fds.color.core.ui.fbGreen.100" : @ {
        @"name" : @"FB Green 100",
        @"hex" : @"#00ff00",
        @"alpha" : @1.0f,
      },
    },
    @"colorUsages" : @ {
      @"fds.color.usage.commentBackground" : @ {
        @"name" : @"Comment Background",
        @"color" : @"fds.color.core.ui.fbBlue.70",
      }
    },
  };

  NSDictionary<NSString *, DEColorStyleModel *> *colors = @{
    @"fds.color.core.ui.fbBlue.70" : [[DEColorStyleModel alloc] initWithIdentifier:@"fds.color.core.ui.fbBlue.70"
                                                                             title:@"FB Blue 70"
                                                                               hex:@"#0000ff"
                                                                          redColor:0
                                                                        greenColor:0
                                                                         blueColor:1
                                                                             alpha:0.7f],
    @"fds.color.core.ui.fbGreen.100" : [[DEColorStyleModel alloc] initWithIdentifier:@"fds.color.core.ui.fbGreen.100"
                                                                               title:@"FB Green 100"
                                                                                 hex:@"#00ff00"
                                                                            redColor:0
                                                                          greenColor:1
                                                                           blueColor:0
                                                                               alpha:1.0f],
  };

  NSDictionary<NSString *, DEColorUsageStyle *> *colorUsageStyles = @{
    @"fds.color.usage.commentBackground" :
      [[DEColorUsageStyle alloc] initWithIdentifier:@"fds.color.usage.commentBackground"
                                               name:@"Comment Background"
                                    colorIdentifier:@"fds.color.core.ui.fbBlue.70"]
  };

  DEColorKitModel *expectedModel = [[DEColorKitModel alloc] initWithVersion:1
                                                                     colors:colors
                                                                colorUsages:colorUsageStyles
                                                                    palette:nil];

  // Test dictionary to color kit
  DEColorKitModel *resultModel = [DEColorKitModel fromDictionaryRepresentation:dictionary];
  XCTAssertTrue([resultModel.colorUsages isEqual:expectedModel.colorUsages]);
  XCTAssertTrue([resultModel.colors isEqual:expectedModel.colors]);
  XCTAssertTrue([resultModel isEqual:expectedModel]);

  // Test converting color kit back to dictionary
  XCTAssertEqualObjects(dictionary, resultModel.dictionaryRepresentation);
}

- (void)testColorKitFiles
{
  {
    NSDictionary<NSString *, id> *dict = [DEColorKitTestUtils colorKitTestFileToDictionary:DEColorKitTestBetaFile];
    DEColorKitModel *model = [DEColorKitModel fromDictionaryRepresentation:dict];
    XCTAssertEqualObjects(model.dictionaryRepresentation, dict);
  }

  {
    NSDictionary<NSString *, id> *dict = [DEColorKitTestUtils colorKitTestFileToDictionary:DEColorKitTestAlphaFile];
    DEColorKitModel *model = [DEColorKitModel fromDictionaryRepresentation:dict];
    XCTAssertEqualObjects(model.dictionaryRepresentation, dict);
  }

  {
    NSDictionary<NSString *, id> *dict = [DEColorKitTestUtils colorKitTestFileToDictionary:DEColorKitTestGammaFile];
    DEColorKitModel *model = [DEColorKitModel fromDictionaryRepresentation:dict];
    XCTAssertEqualObjects(model.dictionaryRepresentation, dict);
  }
}

@end
