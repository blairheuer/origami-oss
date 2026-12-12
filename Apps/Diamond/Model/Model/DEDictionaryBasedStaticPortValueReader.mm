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

#import "DEDictionaryBasedStaticPortValueReader.h"

#import <DEReportObjC/DEReportObjC.h>
#import <Model/DEMainLookup.h>
#import <Model/DEPatchModel.h>
#import <Model/DEPatchModel+Search.h>
#import <Model/DEPortModel.h>

NS_ASSUME_NONNULL_BEGIN

@implementation DEDictionaryBasedStaticPortValueReader {
  DIdentifierDictionary<DEValue *> *_staticValues;
  id<DEMainLookup> _mainLookup;
}

- (instancetype)initWithStaticValues:(DIdentifierDictionary<DEValue *> *)staticValues
                          mainLookup:(id<DEMainLookup>)mainLookup
{
  self = [super init];
  if (self) {
    _staticValues = staticValues;
    _mainLookup = mainLookup;
  }
  return self;
}

- (nullable DEValue *)readStaticValueForMainInputPort:(DEPortModel *)mainInputPort
                                  ofComponentInstance:(DEComponentInstance *)componentInstance
                                              inScope:(DEPatchContainer *)scope
{
  id<DEPatchMain> _Nullable main = [_mainLookup componentAndValuesForInstance:componentInstance];
  if (!main) {
    DEReportMustFix(@"Couldn't find component with prototype '%@' when reading a static value",
                    componentInstance.prototype);
    return nil;
  }

  if (![[main inputs] containsObject:mainInputPort]) {
    DEReportMustFix(@"This port doesn't belong to the component of this instance!");
    return nil;
  }
  DEIdentifierMap map = DEIdentifierMapForCopyingMainComponentToInstance(componentInstance.identifier, main.identifier);
  DEIdentifier instanceInputPortId = map(mainInputPort.identifier);

  if (![componentInstance findInputPort:instanceInputPortId]) {
    DEReportWarning(@"wrong mapping!");
  }

  return _staticValues[instanceInputPortId];
}

@end

@implementation DEDeltaStaticPortValueReader {
  id<DEStaticPortValueReader> _baseStaticPortValueReader;
  NSDictionary<NSNumber *, DEValue *> *_portValuesAdded;
  NSSet<NSNumber *> *_portValuesRemoved;
  id<DEMainLookup> _mainLookup;
}

- (instancetype)initWithBaseStaticPortValueReader:(id<DEStaticPortValueReader>)baseStaticPortValueReader
                                  portValuesAdded:(NSDictionary<NSNumber *, DEValue *> *)portValuesAdded
                                portValuesRemoved:(NSSet<NSNumber *> *)portValuesRemoved
                                       mainLookup:(id<DEMainLookup>)mainLookup
{
  self = [super init];
  if (self) {
    _baseStaticPortValueReader = baseStaticPortValueReader;
    _portValuesAdded = portValuesAdded;
    _portValuesRemoved = portValuesRemoved;
    _mainLookup = mainLookup;
  }
  return self;
}

- (nullable DEValue *)readStaticValueForMainInputPort:(DEPortModel *)mainInputPort
                                  ofComponentInstance:(DEComponentInstance *)componentInstance
                                              inScope:(DEPatchContainer *)scope
{
  id<DEPatchMain> _Nullable main = [_mainLookup componentAndValuesForInstance:componentInstance];
  if (!main) {
    DEReportMustFix(@"Couldn't find component with prototype '%@' when reading a static value",
                    componentInstance.prototype);
    return nil;
  }
  if (![[main inputs] containsObject:mainInputPort]) {
    DEReportMustFix(@"This port doesn't belong to the component of this instance!");
    return nil;
  }
  DEIdentifierMap map = DEIdentifierMapForCopyingMainComponentToInstance(componentInstance.identifier, main.identifier);
  DEIdentifier instanceInputPortId = map(mainInputPort.identifier);

  if ([_portValuesRemoved containsObject:@(instanceInputPortId)]) {
    return nil;
  }
  if (DEValue *added = _portValuesAdded[@(instanceInputPortId)]) {
    return added;
  }

  return [_baseStaticPortValueReader readStaticValueForMainInputPort:mainInputPort
                                                 ofComponentInstance:componentInstance
                                                             inScope:scope];
}

@end

NS_ASSUME_NONNULL_END
