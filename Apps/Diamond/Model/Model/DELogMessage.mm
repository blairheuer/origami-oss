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

#import "DELogMessage.h"

#import <DEReportObjC/DEReportObjC.h>
#import <Model/DEPatchIndexPathModel.h>
#import <ModelSupport/DEModelHash.h>

NS_ASSUME_NONNULL_BEGIN

@implementation DELogMessage

- (instancetype)initWithPatchPath:(DEPatchIndexPathModel *)patchPath
                          message:(NSString *)message
                            value:(nullable NSString *)value
                          logType:(DELogType)logType
{
  return [self initWithPatchPath:patchPath
                         message:message
                           value:value
                         logType:logType
                           frame:0
                            time:0
                       loopIndex:-1
                       valueType:nil];
}

- (instancetype)initWithPatchPath:(DEPatchIndexPathModel *)patchPath
                          message:(NSString *)message
                            value:(nullable NSString *)value
                          logType:(DELogType)logType
                            frame:(int64_t)frame
                             time:(NSTimeInterval)time
                        loopIndex:(int64_t)loopIndex
                        valueType:(nullable NSString *)valueType
{
  DEReportMustFixIfNil(patchPath, @"Expected `patchPath` to be non-nil");
  DEReportMustFixIfNil(message, @"Expected `message` to be non-nil");
  self = [super init];
  if (self) {
    _patchPath = [patchPath copy];
    _message = [message copy];
    _value = [value copy];
    _logType = logType;
    _frame = frame;
    _time = time;
    _loopIndex = loopIndex;
    _valueType = [valueType copy];
  }
  return self;
}

- (id)copyWithZone:(nullable NSZone *)zone
{
  return self;
}

- (BOOL)isEqual:(id)object
{
  if (self == object) {
    return YES;
  }
  if (![object isKindOfClass:[DELogMessage class]]) {
    return NO;
  }
  DELogMessage *other = object;
  return DEModelObjectsEqual(_patchPath, other->_patchPath) && DEModelObjectsEqual(_message, other->_message) &&
    DEModelObjectsEqual(_value, other->_value) && _logType == other->_logType && _frame == other->_frame &&
    _time == other->_time && _loopIndex == other->_loopIndex && DEModelObjectsEqual(_valueType, other->_valueType);
}

- (NSUInteger)hash
{
  NSUInteger hash = DEModelHashCombine(0, _patchPath.hash);
  hash = DEModelHashCombine(hash, _message.hash);
  hash = DEModelHashCombine(hash, _value.hash);
  hash = DEModelHashCombine(hash, static_cast<NSUInteger>(_logType));
  hash = DEModelHashCombine(hash, static_cast<NSUInteger>(_frame));
  hash = DEModelHashCombine(hash, @(_time).hash);
  hash = DEModelHashCombine(hash, static_cast<NSUInteger>(_loopIndex));
  return DEModelHashCombine(hash, _valueType.hash);
}

- (NSString *)description
{
  return [NSString stringWithFormat:@"%@ - \n\t patchPath: %@; \n\t message: %@; \n\t value: %@; \n\t logType: %tu; "
                                    @"\n\t frame: %lld; \n\t time: %f; \n\t loopIndex: %lld; \n\t valueType: %@; \n",
                                    [super description],
                                    _patchPath,
                                    _message,
                                    _value,
                                    static_cast<NSUInteger>(_logType),
                                    _frame,
                                    _time,
                                    _loopIndex,
                                    _valueType];
}

@end

NS_ASSUME_NONNULL_END
