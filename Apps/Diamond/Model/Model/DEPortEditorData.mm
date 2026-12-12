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

#import "DEPortEditorData.h"

#import <Utils/DESafeAccess.h>

@implementation DEPortEditorData {
  NSString *_category;
}

- (nullable instancetype)initWithDictionaryRepresentation:(NSDictionary *)editorDataDictionary
{
  if (![editorDataDictionary isKindOfClass:[NSDictionary class]]) {
    return [self.class defaultEditorData];
  }

  self = [super init];
  if (!self) {
    return nil;
  }

  _hidden = DESafeBool(editorDataDictionary[@"hidden"]);
  _hiddenValue = DESafeBool(editorDataDictionary[@"hiddenValue"]);
  _enumOptions = [DESafeArray(editorDataDictionary[@"enumOptions"]) copy];
  if (auto *const about = DESafeString(editorDataDictionary[@"about"]); about.length) {
    _about = [about copy];
  }
  if (auto *const category = DESafeString(editorDataDictionary[@"category"]); category.length) {
    _category = [category copy];
  }
  _isVariant = DESafeBool(editorDataDictionary[@"isVariant"]);
  _passthroughForPortTag = DESafeNumber(editorDataDictionary[@"passthroughForPortTag"]).unsignedIntegerValue;
  _hasReference = DESafeBool(editorDataDictionary[@"hasReference"]);
  _referencePortTag = DESafeNumber(editorDataDictionary[@"referencePortTag"]).unsignedIntegerValue;
  _aspectRatioConstrained = DESafeBool(editorDataDictionary[@"aspectRatioConstrained"]);
  _hiddenName = DESafeBool(editorDataDictionary[@"hiddenName"]);
  _globalVariableProxy = DESafeBool(editorDataDictionary[@"globalVariableProxy"]);
  _virtualSublayerAutoProp = DESafeBool(editorDataDictionary[@"virtualSublayerAutoProp"]);
  _doNotCopyValueAcrossDeletedConnection = DESafeBool(editorDataDictionary[@"doNotCopyValueAcrossDeletedConnection"]);

  return self;
}

// We are immutable
- (instancetype)copyWithZone:(NSZone *)zone
{
  return self;
}

+ (instancetype)defaultEditorData
{
  return [self editorDataWithHidden:NO
                              hiddenValue:NO
                              enumOptions:nil
                                    about:nil
                                 category:nil
                                isVariant:NO
                    passthroughForPortTag:0
                             hasReference:NO
                         referencePortTag:0
                   aspectRatioConstrained:NO
                               hiddenName:NO
                      globalVariableProxy:NO
                  virtualSublayerAutoProp:NO
    doNotCopyValueAcrossDeletedConnection:NO];
}

+ (instancetype)editorDataWithHidden:(BOOL)hidden
                            hiddenValue:(BOOL)hiddenValue
                            enumOptions:(NSArray<NSString *> *)enumOptions
                                  about:(NSString *)about
                               category:(NSString *)category
                              isVariant:(BOOL)isVariant
                  passthroughForPortTag:(NSUInteger)passthroughForPortTag
                           hasReference:(BOOL)hasReference
                       referencePortTag:(NSUInteger)referencePortTag
                 aspectRatioConstrained:(BOOL)aspectRatioConstrained
                             hiddenName:(BOOL)hiddenName
                    globalVariableProxy:(BOOL)globalVariableProxy
                virtualSublayerAutoProp:(BOOL)virtualSublayerAutoProp
  doNotCopyValueAcrossDeletedConnection:(BOOL)doNotCopyValueAcrossDeletedConnection
{
  DEPortEditorData *o = [DEPortEditorData new];
  if (o) {
    o->_hidden = hidden;
    o->_hiddenValue = hiddenValue;
    o->_enumOptions = [enumOptions copy];
    o->_about = about.length ? [about copy] : nil;
    o->_category = category.length ? [category copy] : nil;
    o->_isVariant = isVariant;
    o->_passthroughForPortTag = passthroughForPortTag;
    o->_hasReference = hasReference;
    o->_referencePortTag = referencePortTag;
    o->_aspectRatioConstrained = aspectRatioConstrained;
    o->_hiddenName = hiddenName;
    o->_globalVariableProxy = globalVariableProxy;
    o->_virtualSublayerAutoProp = virtualSublayerAutoProp;
    o->_doNotCopyValueAcrossDeletedConnection = doNotCopyValueAcrossDeletedConnection;
  }
  return o;
}

+ (instancetype)hidePort
{
  return [[self defaultEditorData] withHidden:YES];
}

+ (instancetype)hideValue
{
  return [[self defaultEditorData] withHiddenValue:YES];
}

- (BOOL)isEqual:(id)object
{
  if (object == self) {
    return YES;
  }

  return [object isKindOfClass:self.class] && [self isEqualToEditorData:object];
}

- (BOOL)isEqualToEditorData:(DEPortEditorData *)other
{
  if (other == self) {
    return YES;
  }

  return other && _hidden == other->_hidden && _hiddenValue == other->_hiddenValue &&
    (_enumOptions == other->_enumOptions || [_enumOptions isEqualToArray:other->_enumOptions]) &&
    _passthroughForPortTag == other->_passthroughForPortTag &&
    (_about == other->_about || [_about isEqualToString:other->_about]) &&
    (_category == other->_category || [_category isEqualToString:other->_category]) &&
    _isVariant == other->_isVariant && _hasReference == other->_hasReference &&
    _referencePortTag == other->_referencePortTag && _aspectRatioConstrained == other->_aspectRatioConstrained &&
    _hiddenName == other->_hiddenName && _globalVariableProxy == other->_globalVariableProxy &&
    _virtualSublayerAutoProp == other->_virtualSublayerAutoProp;
}

- (NSDictionary *)dictionaryRepresentation
{
  NSMutableDictionary *d = [NSMutableDictionary dictionary];
  if (_hidden) {
    d[@"hidden"] = @YES;
  }
  if (_hiddenValue) {
    d[@"hiddenValue"] = @YES;
  }
  if (_enumOptions) {
    d[@"enumOptions"] = _enumOptions;
  }
  if (_isVariant) {
    d[@"isVariant"] = @YES;
  }
  if (_passthroughForPortTag) {
    d[@"passthroughForPortTag"] = @(_passthroughForPortTag);
  }
  if (_about.length > 0) {
    d[@"about"] = _about;
  }
  if (_category.length > 0) {
    d[@"category"] = _category;
  }
  if (_hasReference) {
    d[@"hasReference"] = @YES;
  }
  if (_referencePortTag) {
    d[@"referencePortTag"] = @(_referencePortTag);
  }
  if (_aspectRatioConstrained) {
    d[@"aspectRatioConstrained"] = @YES;
  }
  if (_hiddenName) {
    d[@"hiddenName"] = @YES;
  }
  if (_globalVariableProxy) {
    d[@"globalVariableProxy"] = @YES;
  }
  if (_virtualSublayerAutoProp) {
    d[@"virtualSublayerAutoProp"] = @YES;
  }
  if (_doNotCopyValueAcrossDeletedConnection) {
    d[@"doNotCopyValueAcrossDeletedConnection"] = @YES;
  }

  return d;
}

- (NSString *)category
{
  return [_category stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceAndNewlineCharacterSet]];
}

#pragma mark - Mutations

- (instancetype)withHidden:(BOOL)hidden
{
  return [DEPortEditorData editorDataWithHidden:hidden
                                    hiddenValue:self.hiddenValue
                                    enumOptions:self.enumOptions
                                          about:self.about
                                       category:self.category
                                      isVariant:self.isVariant
                          passthroughForPortTag:self.passthroughForPortTag
                                   hasReference:self.hasReference
                               referencePortTag:self.referencePortTag
                         aspectRatioConstrained:self.aspectRatioConstrained
                                     hiddenName:self.hiddenName
                            globalVariableProxy:self.globalVariableProxy
                        virtualSublayerAutoProp:self.virtualSublayerAutoProp
          doNotCopyValueAcrossDeletedConnection:self.doNotCopyValueAcrossDeletedConnection];
}

- (instancetype)withHiddenValue:(BOOL)hiddenValue
{
  return [DEPortEditorData editorDataWithHidden:self.hidden
                                    hiddenValue:hiddenValue
                                    enumOptions:self.enumOptions
                                          about:self.about
                                       category:self.category
                                      isVariant:self.isVariant
                          passthroughForPortTag:self.passthroughForPortTag
                                   hasReference:self.hasReference
                               referencePortTag:self.referencePortTag
                         aspectRatioConstrained:self.aspectRatioConstrained
                                     hiddenName:self.hiddenName
                            globalVariableProxy:self.globalVariableProxy
                        virtualSublayerAutoProp:self.virtualSublayerAutoProp
          doNotCopyValueAcrossDeletedConnection:self.doNotCopyValueAcrossDeletedConnection];
}

- (instancetype)withEnumOptions:(NSArray<NSString *> *)enumOptions
{
  return [DEPortEditorData editorDataWithHidden:self.hidden
                                    hiddenValue:self.hiddenValue
                                    enumOptions:enumOptions
                                          about:self.about
                                       category:self.category
                                      isVariant:self.isVariant
                          passthroughForPortTag:self.passthroughForPortTag
                                   hasReference:self.hasReference
                               referencePortTag:self.referencePortTag
                         aspectRatioConstrained:self.aspectRatioConstrained
                                     hiddenName:self.hiddenName
                            globalVariableProxy:self.globalVariableProxy
                        virtualSublayerAutoProp:self.virtualSublayerAutoProp
          doNotCopyValueAcrossDeletedConnection:self.doNotCopyValueAcrossDeletedConnection];
}

- (instancetype)withCategory:(NSString *)category
{
  return [DEPortEditorData editorDataWithHidden:self.hidden
                                    hiddenValue:self.hiddenValue
                                    enumOptions:self.enumOptions
                                          about:self.about
                                       category:category
                                      isVariant:self.isVariant
                          passthroughForPortTag:self.passthroughForPortTag
                                   hasReference:self.hasReference
                               referencePortTag:self.referencePortTag
                         aspectRatioConstrained:self.aspectRatioConstrained
                                     hiddenName:self.hiddenName
                            globalVariableProxy:self.globalVariableProxy
                        virtualSublayerAutoProp:self.virtualSublayerAutoProp
          doNotCopyValueAcrossDeletedConnection:self.doNotCopyValueAcrossDeletedConnection];
}

- (instancetype)withIsVariant:(BOOL)isVariant
{
  return [DEPortEditorData editorDataWithHidden:self.hidden
                                    hiddenValue:self.hiddenValue
                                    enumOptions:self.enumOptions
                                          about:self.about
                                       category:self.category
                                      isVariant:isVariant
                          passthroughForPortTag:self.passthroughForPortTag
                                   hasReference:self.hasReference
                               referencePortTag:self.referencePortTag
                         aspectRatioConstrained:self.aspectRatioConstrained
                                     hiddenName:self.hiddenName
                            globalVariableProxy:self.globalVariableProxy
                        virtualSublayerAutoProp:self.virtualSublayerAutoProp
          doNotCopyValueAcrossDeletedConnection:self.doNotCopyValueAcrossDeletedConnection];
}

- (instancetype)withAbout:(NSString *)about
{
  return [DEPortEditorData editorDataWithHidden:self.hidden
                                    hiddenValue:self.hiddenValue
                                    enumOptions:self.enumOptions
                                          about:about
                                       category:self.category
                                      isVariant:self.isVariant
                          passthroughForPortTag:self.passthroughForPortTag
                                   hasReference:self.hasReference
                               referencePortTag:self.referencePortTag
                         aspectRatioConstrained:self.aspectRatioConstrained
                                     hiddenName:self.hiddenName
                            globalVariableProxy:self.globalVariableProxy
                        virtualSublayerAutoProp:self.virtualSublayerAutoProp
          doNotCopyValueAcrossDeletedConnection:self.doNotCopyValueAcrossDeletedConnection];
}

- (instancetype)withReferenceRemoved
{
  return [DEPortEditorData editorDataWithHidden:self.hidden
                                    hiddenValue:self.hiddenValue
                                    enumOptions:self.enumOptions
                                          about:self.about
                                       category:self.category
                                      isVariant:self.isVariant
                          passthroughForPortTag:self.passthroughForPortTag
                                   hasReference:NO
                               referencePortTag:DEIdentifierInvalid
                         aspectRatioConstrained:self.aspectRatioConstrained
                                     hiddenName:self.hiddenName
                            globalVariableProxy:self.globalVariableProxy
                        virtualSublayerAutoProp:self.virtualSublayerAutoProp
          doNotCopyValueAcrossDeletedConnection:self.doNotCopyValueAcrossDeletedConnection];
}

- (instancetype)withAspectRatioConstrained:(BOOL)aspectRatioConstrained
{
  return [DEPortEditorData editorDataWithHidden:self.hidden
                                    hiddenValue:self.hiddenValue
                                    enumOptions:self.enumOptions
                                          about:self.about
                                       category:self.category
                                      isVariant:self.isVariant
                          passthroughForPortTag:self.passthroughForPortTag
                                   hasReference:self.hasReference
                               referencePortTag:self.referencePortTag
                         aspectRatioConstrained:aspectRatioConstrained
                                     hiddenName:self.hiddenName
                            globalVariableProxy:self.globalVariableProxy
                        virtualSublayerAutoProp:self.virtualSublayerAutoProp
          doNotCopyValueAcrossDeletedConnection:self.doNotCopyValueAcrossDeletedConnection];
}

- (instancetype)withGlobalVariableProxy:(BOOL)globalVariableProxy
{
  return [DEPortEditorData editorDataWithHidden:self.hidden
                                    hiddenValue:self.hiddenValue
                                    enumOptions:self.enumOptions
                                          about:self.about
                                       category:self.category
                                      isVariant:self.isVariant
                          passthroughForPortTag:self.passthroughForPortTag
                                   hasReference:self.hasReference
                               referencePortTag:self.referencePortTag
                         aspectRatioConstrained:self.aspectRatioConstrained
                                     hiddenName:self.hiddenName
                            globalVariableProxy:globalVariableProxy
                        virtualSublayerAutoProp:self.virtualSublayerAutoProp
          doNotCopyValueAcrossDeletedConnection:self.doNotCopyValueAcrossDeletedConnection];
}

- (instancetype)withVirtualSublayerAutoProp:(BOOL)virtualSublayerAutoProp
{
  return [DEPortEditorData editorDataWithHidden:self.hidden
                                    hiddenValue:self.hiddenValue
                                    enumOptions:self.enumOptions
                                          about:self.about
                                       category:self.category
                                      isVariant:self.isVariant
                          passthroughForPortTag:self.passthroughForPortTag
                                   hasReference:self.hasReference
                               referencePortTag:self.referencePortTag
                         aspectRatioConstrained:self.aspectRatioConstrained
                                     hiddenName:self.hiddenName
                            globalVariableProxy:self.globalVariableProxy
                        virtualSublayerAutoProp:virtualSublayerAutoProp
          doNotCopyValueAcrossDeletedConnection:self.doNotCopyValueAcrossDeletedConnection];
}

- (instancetype)withDoNotCopyValueAcrossDeletedConnection:(BOOL)doNotCopyValueAcrossDeletedConnection
{
  return [DEPortEditorData editorDataWithHidden:self.hidden
                                    hiddenValue:self.hiddenValue
                                    enumOptions:self.enumOptions
                                          about:self.about
                                       category:self.category
                                      isVariant:self.isVariant
                          passthroughForPortTag:self.passthroughForPortTag
                                   hasReference:self.hasReference
                               referencePortTag:self.referencePortTag
                         aspectRatioConstrained:self.aspectRatioConstrained
                                     hiddenName:self.hiddenName
                            globalVariableProxy:self.globalVariableProxy
                        virtualSublayerAutoProp:self.virtualSublayerAutoProp
          doNotCopyValueAcrossDeletedConnection:doNotCopyValueAcrossDeletedConnection];
}

@end
