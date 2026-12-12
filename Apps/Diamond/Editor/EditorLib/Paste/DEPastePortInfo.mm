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

#import "DEPastePortInfo.h"

#import <EditorLib/DEPortModel+NSPasteboardWriting.h>

static NSString *const kDEPastePortInfoPasteboardType = @"com.facebook.diamond.ports";
static NSString *const kDEPasteInputPorts = @"inputs";
static NSString *const kDEPasteOutputPorts = @"outputs";

@implementation DEPastePortInfo {
  NSArray<DEPortModel *> *_inputs;
  NSArray<DEPortModel *> *_outputs;
}

+ (BOOL)pasteboardContainsUsableData:(NSPasteboard *)pasteboard
{
  return [pasteboard availableTypeFromArray:@[ kDEPastePortInfoPasteboardType ]] != nil;
}

+ (nullable instancetype)pasteInfoWithInputPorts:(NSArray<DEPortModel *> *)inputs
                                      outputPort:(NSArray<DEPortModel *> *)outputs
{
  DEPastePortInfo *pasteInfo = [[self alloc] init];
  if (!pasteInfo) {
    return nil;
  }

  pasteInfo->_inputs = [inputs copy];
  pasteInfo->_outputs = [outputs copy];

  return pasteInfo;
}

+ (nullable instancetype)pasteInfoFromPasteboard:(NSPasteboard *)pasteboard
{
  // Get the paste info dictionary from the pasteboard.
  NSDictionary<NSString *, NSArray<NSData *> *> *pasteInfoDictionary =
    [pasteboard propertyListForType:kDEPastePortInfoPasteboardType];
  if (!pasteInfoDictionary) {
    return nil;
  }

  auto serializedInputs = pasteInfoDictionary[kDEPasteInputPorts];

  NSMutableArray<DEPortModel *> *inputs = [NSMutableArray array];
  for (NSData *portData in serializedInputs) {
    if (auto port = DEPortModelFromPasteboardData(portData)) {
      [inputs addObject:port];
    }
  }

  auto serializedOutputs = pasteInfoDictionary[kDEPasteOutputPorts];

  NSMutableArray<DEPortModel *> *outputs = [NSMutableArray array];
  for (NSData *portData in serializedOutputs) {
    if (auto port = DEPortModelFromPasteboardData(portData)) {
      [outputs addObject:port];
    }
  }

  return [self pasteInfoWithInputPorts:inputs outputPort:outputs];
}

- (NSArray<DEPortModel *> *)inputPorts
{
  return _inputs;
}

- (NSArray<DEPortModel *> *)outputPorts
{
  return _outputs;
}

- (BOOL)writeToPasteboard:(NSPasteboard *)pasteboard
{
  [pasteboard clearContents];

  // Serialize the ports into data.
  NSMutableArray<NSData *> *serializedInputsArray = [NSMutableArray arrayWithCapacity:_inputs.count];
  for (DEPortModel *port in _inputs) {
    [serializedInputsArray addObject:DESerializeForPasteboard(port)];
  }

  NSMutableArray<NSData *> *serializedOutputArray = [NSMutableArray arrayWithCapacity:_outputs.count];
  for (DEPortModel *port in _outputs) {
    [serializedOutputArray addObject:DESerializeForPasteboard(port)];
  }

  NSDictionary<NSString *, NSArray<NSData *> *> *serializedPorts =
    @{kDEPasteInputPorts : serializedInputsArray, kDEPasteOutputPorts : serializedOutputArray};

  if (serializedPorts.count == 0) {
    return NO;
  }

  return [pasteboard setPropertyList:serializedPorts forType:kDEPastePortInfoPasteboardType];
}

#pragma mark - Misc

#pragma mark -

- (id)copyWithZone:(NSZone *)zone
{
  return self;
}

- (NSUInteger)hash
{
  return _inputs.hash ^ _outputs.hash;
}

- (BOOL)isEqual:(id)object
{
  if (self == object) {
    return YES;
  }

  return [object isKindOfClass:self.class] && [self isEqualToPastePortInfo:object];
}

- (BOOL)isEqualToPastePortInfo:(DEPastePortInfo *)other
{
  if (self == other) {
    return YES;
  }

  return other && (_inputs == other->_inputs || [_inputs isEqualToArray:other->_inputs]) &&
    (_outputs == other->_outputs || [_outputs isEqualToArray:other->_outputs]);
}

- (NSString *)description
{
  return [NSString stringWithFormat:@"<%@ %p \ninputs:%@\noutputs:%@\n>", self.class, self, _inputs, _outputs];
}

@end
