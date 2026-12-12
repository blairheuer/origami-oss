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

#import "DEColorKitTestUtils.h"

#import <EditorLib/DEColorUsageStyleAndModel.h>
#import <Model/DEColorKitModel+JSON.h>
#import <Model/DEColorStyleModel.h>
#import <Model/DEColorUsageStyle.h>

@implementation DEColorKitTestUtils

+ (DEColorKitModel *)colorKitModelForTestFile:(NSString *)fileName
{
  return [DEColorKitModel fromDictionaryRepresentation:[self colorKitTestFileToDictionary:fileName]];
}

+ (NSDictionary<NSString *, id> *)colorKitTestFileToDictionary:(NSString *)fileName
{
  NSURL *fileUrl = [[NSBundle bundleForClass:self.class] URLForResource:fileName
                                                          withExtension:@"json"
                                                           subdirectory:@"TestData"];
  NSData *data = [[NSData alloc] initWithContentsOfURL:fileUrl options:NSDataReadingMappedIfSafe error:nil];
  NSDictionary<NSString *, id> *dict = [NSJSONSerialization JSONObjectWithData:data options:0 error:nil];
  return dict;
}

+ (DEColorUsageStyleAndModel *)usageModelWithIdentifier:(NSString *)usageIdentifier
                                                   name:(NSString *)name
                                                  color:(DEColorStyleModel *)color
{
  return [[DEColorUsageStyleAndModel alloc]
    initWithUsageStyle:[[DEColorUsageStyle alloc] initWithIdentifier:usageIdentifier
                                                                name:name
                                                     colorIdentifier:color.identifier]
            styleModel:color];
}

@end
