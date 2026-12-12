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

#import "DEMCPToolResult.h"

#import <DEReportObjC/DEReportObjC.h>

typedef NS_ENUM(NSUInteger, DEMCPToolResultSubtype) {
  DEMCPToolResultSubtypeSuccess,
  DEMCPToolResultSubtypeError,
};

NS_ASSUME_NONNULL_BEGIN

@interface DEMCPToolResult ()
- (instancetype)initWithSubtype:(DEMCPToolResultSubtype)subtype NS_DESIGNATED_INITIALIZER;
@end

@implementation DEMCPToolResult {
  DEMCPToolResultSubtype _subtype;
  id _success_JSONObject;
  NSString *_error_message;
}

+ (instancetype)successWithJSONObject:(id)JSONObject
{
  DEMCPToolResult *object = [[self alloc] initWithSubtype:DEMCPToolResultSubtypeSuccess];
  object->_success_JSONObject = JSONObject;
  return object;
}

+ (instancetype)successWithJSONObject:(id)JSONObject PNGImage:(NSData *)PNGImage
{
  DEMCPToolResult *object = [self successWithJSONObject:JSONObject];
  object->_PNGImage = [PNGImage copy];
  return object;
}

+ (instancetype)errorWithMessage:(NSString *)message
{
  DEMCPToolResult *object = [[self alloc] initWithSubtype:DEMCPToolResultSubtypeError];
  object->_error_message = [message copy];
  return object;
}

- (instancetype)initWithSubtype:(DEMCPToolResultSubtype)subtype
{
  self = [super init];
  if (self) {
    _subtype = subtype;
  }
  return self;
}

- (NSString *)description
{
  switch (_subtype) {
    case DEMCPToolResultSubtypeSuccess:
      return
        [NSString stringWithFormat:@"%@ - success \n\t JSONObject: %@; \n", [super description], _success_JSONObject];
    case DEMCPToolResultSubtypeError:
      return [NSString stringWithFormat:@"%@ - error \n\t message: %@; \n", [super description], _error_message];
    default:
      DEReportMustFix(@"Unknown DEMCPToolResult subtype: %tu", static_cast<NSUInteger>(_subtype));
      return [super description];
  }
}

- (id)mapSuccess:(NS_NOESCAPE DEMCPToolResultSuccessMapper)success error:(NS_NOESCAPE DEMCPToolResultErrorMapper)error
{
  switch (_subtype) {
    case DEMCPToolResultSubtypeSuccess:
      return success(_success_JSONObject);
    case DEMCPToolResultSubtypeError:
      return error(_error_message);
    default:
      DEReportMustFix(@"Unknown DEMCPToolResult subtype: %tu", static_cast<NSUInteger>(_subtype));
      return error(@"Unknown tool result");
  }
}

@end

NS_ASSUME_NONNULL_END
