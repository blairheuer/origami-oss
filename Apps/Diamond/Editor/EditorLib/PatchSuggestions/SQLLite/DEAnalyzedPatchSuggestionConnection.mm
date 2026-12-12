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

#import "DEAnalyzedPatchSuggestionConnection.h"

#import <DEReportObjC/DEReportObjC.h>
#import <ModelSupport/DEModelHash.h>

NS_ASSUME_NONNULL_BEGIN

@implementation DEAnalyzedPatchSuggestionConnection

- (instancetype)initWithFromPatchPrototype:(NSString *)fromPatchPrototype
                          fromPatchBuiltin:(NSUInteger)fromPatchBuiltin
                             fromPatchType:(NSInteger)fromPatchType
                          fromPatchSubtype:(NSInteger)fromPatchSubtype
                            outputPortType:(NSUInteger)outputPortType
                         outputPortSubtype:(NSInteger)outputPortSubtype
                             outputPortTag:(NSUInteger)outputPortTag
                          toPatchPrototype:(NSString *)toPatchPrototype
                            toPatchBuiltin:(NSUInteger)toPatchBuiltin
                               toPatchType:(NSInteger)toPatchType
                            toPatchSubtype:(NSInteger)toPatchSubtype
                             inputPortType:(NSUInteger)inputPortType
                          inputPortSubtype:(NSInteger)inputPortSubtype
                              inputPortTag:(NSUInteger)inputPortTag
               countOfIdenticalConnections:(NSUInteger)countOfIdenticalConnections
{
  DEReportMustFixIfNil(fromPatchPrototype, @"Expected `fromPatchPrototype` to be non-nil");
  DEReportMustFixIfNil(toPatchPrototype, @"Expected `toPatchPrototype` to be non-nil");
  self = [super init];
  if (self) {
    _fromPatchPrototype = [fromPatchPrototype copy];
    _fromPatchBuiltin = fromPatchBuiltin;
    _fromPatchType = fromPatchType;
    _fromPatchSubtype = fromPatchSubtype;
    _outputPortType = outputPortType;
    _outputPortSubtype = outputPortSubtype;
    _outputPortTag = outputPortTag;
    _toPatchPrototype = [toPatchPrototype copy];
    _toPatchBuiltin = toPatchBuiltin;
    _toPatchType = toPatchType;
    _toPatchSubtype = toPatchSubtype;
    _inputPortType = inputPortType;
    _inputPortSubtype = inputPortSubtype;
    _inputPortTag = inputPortTag;
    _countOfIdenticalConnections = countOfIdenticalConnections;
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
  if (![object isKindOfClass:[DEAnalyzedPatchSuggestionConnection class]]) {
    return NO;
  }
  DEAnalyzedPatchSuggestionConnection *other = object;
  return DEModelObjectsEqual(_fromPatchPrototype, other->_fromPatchPrototype) &&
    _fromPatchBuiltin == other->_fromPatchBuiltin && _fromPatchType == other->_fromPatchType &&
    _fromPatchSubtype == other->_fromPatchSubtype && _outputPortType == other->_outputPortType &&
    _outputPortSubtype == other->_outputPortSubtype && _outputPortTag == other->_outputPortTag &&
    DEModelObjectsEqual(_toPatchPrototype, other->_toPatchPrototype) && _toPatchBuiltin == other->_toPatchBuiltin &&
    _toPatchType == other->_toPatchType && _toPatchSubtype == other->_toPatchSubtype &&
    _inputPortType == other->_inputPortType && _inputPortSubtype == other->_inputPortSubtype &&
    _inputPortTag == other->_inputPortTag && _countOfIdenticalConnections == other->_countOfIdenticalConnections;
}

- (NSUInteger)hash
{
  NSUInteger hash = DEModelHashCombine(0, _fromPatchPrototype.hash);
  hash = DEModelHashCombine(hash, _fromPatchBuiltin);
  hash = DEModelHashCombine(hash, static_cast<NSUInteger>(_fromPatchType));
  hash = DEModelHashCombine(hash, static_cast<NSUInteger>(_fromPatchSubtype));
  hash = DEModelHashCombine(hash, _outputPortType);
  hash = DEModelHashCombine(hash, static_cast<NSUInteger>(_outputPortSubtype));
  hash = DEModelHashCombine(hash, _outputPortTag);
  hash = DEModelHashCombine(hash, _toPatchPrototype.hash);
  hash = DEModelHashCombine(hash, _toPatchBuiltin);
  hash = DEModelHashCombine(hash, static_cast<NSUInteger>(_toPatchType));
  hash = DEModelHashCombine(hash, static_cast<NSUInteger>(_toPatchSubtype));
  hash = DEModelHashCombine(hash, _inputPortType);
  hash = DEModelHashCombine(hash, static_cast<NSUInteger>(_inputPortSubtype));
  hash = DEModelHashCombine(hash, _inputPortTag);
  return DEModelHashCombine(hash, _countOfIdenticalConnections);
}

- (NSString *)description
{
  return [NSString
    stringWithFormat:
      @"%@ - \n\t fromPatchPrototype: %@; \n\t fromPatchBuiltin: %lu; \n\t fromPatchType: %ld; \n\t fromPatchSubtype: %ld; \n\t outputPortType: %lu; \n\t outputPortSubtype: %ld; \n\t outputPortTag: %lu; \n\t toPatchPrototype: %@; \n\t toPatchBuiltin: %lu; \n\t toPatchType: %ld; \n\t toPatchSubtype: %ld; \n\t inputPortType: %lu; \n\t inputPortSubtype: %ld; \n\t inputPortTag: %lu; \n\t countOfIdenticalConnections: %lu; \n",
      [super description],
      _fromPatchPrototype,
      static_cast<unsigned long>(_fromPatchBuiltin),
      static_cast<long>(_fromPatchType),
      static_cast<long>(_fromPatchSubtype),
      static_cast<unsigned long>(_outputPortType),
      static_cast<long>(_outputPortSubtype),
      static_cast<unsigned long>(_outputPortTag),
      _toPatchPrototype,
      static_cast<unsigned long>(_toPatchBuiltin),
      static_cast<long>(_toPatchType),
      static_cast<long>(_toPatchSubtype),
      static_cast<unsigned long>(_inputPortType),
      static_cast<long>(_inputPortSubtype),
      static_cast<unsigned long>(_inputPortTag),
      static_cast<unsigned long>(_countOfIdenticalConnections)];
}

@end

NS_ASSUME_NONNULL_END
