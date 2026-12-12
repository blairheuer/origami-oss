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

#import "DEPortModel+Mutations.h"

#import <DEReportObjC/DEReportObjC.h>
#import <Model/DEPortEditorData.h>
#import <Model/DETypeInfo.h>
#import <Model/DETypeInfo+Utils.h>
#import <Model/DEValue.h>
#import <Model/DEValue+DefaultValue.h>

@implementation DEPortModel (Mutations)

- (instancetype)modelByApplyingEditorData:(nonnull DEPortEditorData *)editorData
{
  return [[DEPortModel alloc] initWithName:self.name
                                identifier:self.identifier
                                       tag:self.tag
                                  typeInfo:self.typeInfo
                              defaultValue:self.defaultValue
                                editorData:editorData
                              loopBehavior:self.loopBehavior
                             virtualPortID:self.virtualPortID];
}

- (instancetype)modelWithIdentifier:(DEIdentifier)identifier
{
  return [[DEPortModel alloc] initWithName:self.name
                                identifier:identifier
                                       tag:self.tag
                                  typeInfo:self.typeInfo
                              defaultValue:self.defaultValue
                                editorData:self.editorData
                              loopBehavior:self.loopBehavior
                             virtualPortID:self.virtualPortID];
}

- (instancetype)modelWithTag:(DEIdentifier)tag
{
  return [[DEPortModel alloc] initWithName:self.name
                                identifier:self.identifier
                                       tag:tag
                                  typeInfo:self.typeInfo
                              defaultValue:self.defaultValue
                                editorData:self.editorData
                              loopBehavior:self.loopBehavior
                             virtualPortID:self.virtualPortID];
}

- (instancetype)modelWithName:(NSString *)name
{
  return [[DEPortModel alloc] initWithName:name
                                identifier:self.identifier
                                       tag:self.tag
                                  typeInfo:self.typeInfo
                              defaultValue:self.defaultValue
                                editorData:self.editorData
                              loopBehavior:self.loopBehavior
                             virtualPortID:self.virtualPortID];
}

- (instancetype)modelWithDefaultInputNameIfBlank
{
  return self.name.length > 0 ? self : [self modelWithName:NSLocalizedString(@"Input", nil)];
}

- (instancetype)modelWithDefaultOutputNameIfBlank
{
  return self.name.length > 0 ? self : [self modelWithName:NSLocalizedString(@"Output", nil)];
}

- (instancetype)modelWithTypeInfo:(DETypeInfo *)typeInfo
{
  // If our type has changed, then we want to reset our default value to match that type
  // If we've just changed things like min/max constraints then we don't want to change our default value
  BOOL typeChanged =
    self.typeInfo.type != typeInfo.type || !DEValueSubtypesAreEqual(self.typeInfo.subtype, typeInfo.subtype);
  DEValue *defaultValue = self.defaultValue;

  if (typeChanged) {
    // Our type changed so we can reset our default value entirely
    defaultValue = [DEValue defaultValueWithType:typeInfo.type hint:typeInfo.subtype];
  } else {
    // Type hasn't changed but other info did so try to constrain if needed
    defaultValue = [typeInfo valueAfterConstrainingToMinMax:defaultValue];
  }

  // Make sure we also update our default value to reflect the new type of the port
  return [[DEPortModel alloc] initWithName:self.name
                                identifier:self.identifier
                                       tag:self.tag
                                  typeInfo:typeInfo
                              defaultValue:defaultValue
                                editorData:self.editorData
                              loopBehavior:self.loopBehavior
                             virtualPortID:self.virtualPortID];
}

- (instancetype)modelWithDefaultValue:(DEValue *)defaultValue
{
  // defaultValue can't be nil, if so we should bail
  if (!defaultValue) {
    DEReportMustFix(@"Default value can't be nil");
    return self;
  }

  DEValue *newDefault = defaultValue;
  // Assert our value types match
  if (defaultValue.type != self.typeInfo.type) {
    DEReportMustFix(@"Default value MUST match the type of the port");
    newDefault = [newDefault valueWithTypeInfo:self.typeInfo];
  }

  return [[DEPortModel alloc] initWithName:self.name
                                identifier:self.identifier
                                       tag:self.tag
                                  typeInfo:self.typeInfo
                              defaultValue:newDefault
                                editorData:self.editorData
                              loopBehavior:self.loopBehavior
                             virtualPortID:self.virtualPortID];
}

- (instancetype)modelWithLoopBehavior:(DEPortLoopBehavior)loopBehavior
{
  return [[DEPortModel alloc] initWithName:self.name
                                identifier:self.identifier
                                       tag:self.tag
                                  typeInfo:self.typeInfo
                              defaultValue:self.defaultValue
                                editorData:self.editorData
                              loopBehavior:loopBehavior
                             virtualPortID:self.virtualPortID];
}

- (instancetype)modelWithVirtualPortID:(DEIdentifier)virtualPortID
{
  return [[DEPortModel alloc] initWithName:self.name
                                identifier:self.identifier
                                       tag:self.tag
                                  typeInfo:self.typeInfo
                              defaultValue:self.defaultValue
                                editorData:self.editorData
                              loopBehavior:self.loopBehavior
                             virtualPortID:virtualPortID];
}

@end
