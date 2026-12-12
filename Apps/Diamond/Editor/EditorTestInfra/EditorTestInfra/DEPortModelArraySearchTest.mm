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

#import "DEPortModelArraySearchTest.h"

#import <EngineTypeAdapter/objc_interop.h>
#import <Model/DEPortModel.h>
#import <Utils/NSArray+DAdditions.h>

NS_ASSUME_NONNULL_BEGIN

@implementation DEPortModelArraySearchTest

+ (nullable DEPortModel *)findPortWithCaseInsensitiveNameAndStrippedWhitespaces:(const std::string &)name
                                                                        inPorts:(NSArray<DEPortModel *> *)ports
{
  NSString *strName = diamond::toNSString(name);
  strName = [[strName stringByReplacingOccurrencesOfString:@" " withString:@""] lowercaseString];
  return [ports de_firstObjectPassingTest:^BOOL(DEPortModel *obj, NSUInteger idx, BOOL *stop) {
    NSString *portName = [[obj.name stringByReplacingOccurrencesOfString:@" " withString:@""] lowercaseString];
    return ([portName isEqualToString:strName]);
  }];
}

@end

NS_ASSUME_NONNULL_END
