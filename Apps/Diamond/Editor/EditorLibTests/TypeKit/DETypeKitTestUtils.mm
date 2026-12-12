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

#import "DETypeKitTestUtils.h"

#import <Model/DETextStyleConfigModel+JSON.h>
#import <Model/DETextStyleModel+JSON.h>
#import <Model/DETypeKitModel+JSON.h>

@implementation DETypeKitTestUtils
+ (DETypeKitModel *)typeKitModelForTestFile:(NSString *)fileName
{
  return [DETypeKitModel fromDictionaryRepresentation:[self typeKitTestFileToDictionary:fileName]];
}

+ (NSDictionary<NSString *, id> *)typeKitTestFileToDictionary:(NSString *)fileName
{
  NSURL *fileUrl = [[NSBundle bundleForClass:self.class] URLForResource:fileName
                                                          withExtension:@"json"
                                                           subdirectory:@"TestData"];
  NSData *data = [[NSData alloc] initWithContentsOfURL:fileUrl options:NSDataReadingMappedIfSafe error:nil];
  NSDictionary<NSString *, id> *dict = [NSJSONSerialization JSONObjectWithData:data options:0 error:nil];
  return dict;
}

@end
