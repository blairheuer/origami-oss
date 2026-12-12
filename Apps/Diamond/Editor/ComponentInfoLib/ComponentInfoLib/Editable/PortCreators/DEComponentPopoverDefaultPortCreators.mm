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

#import "DEComponentPopoverDefaultPortCreators.h"

#import <Engine/builtins/layers.h>
#import <Engine/util/layer_port_creation.h>
#import <Model/DEIdentifier.h>
#import <Model/DEModelWireModel.h>
#import <Model/DEPortEditorData.h>
#import <Model/DEPortModel.h>
#import <Model/DEPortModel+Mutations.h>
#import <Model/DETypeInfo+Factories.h>
#import <Model/DETypeInfo+Mutations.h>
#import <Model/DEValue.h>
#import <Model/DEValueType.h>
#include <PreferencesEngine/Preferences.h>

using namespace diamond;
using namespace diamond::engine;

static NSArray<DEPortModel *> *portsFromWirePorts(std::vector<engine::Port> enginePorts)
{
  NSMutableArray *ports = [NSMutableArray array];
  for (const auto &port : enginePorts) {
    [ports addObject:portModelFromWirePort(port)];
  }
  return ports;
}

@implementation DEComponentPopoverEmptyPortCreator

- (NSString *)displayName
{
  return NSLocalizedString(@"Add Port", nil);
}

- (NSArray<DEPortModel *> *)inputPortsToCreate
{
  return @[ [[DEPortModel alloc] initWithName:NSLocalizedString(@"Input", @"Menu item for adding an input")
                                   identifier:DEIdentifierCreate()
                                          tag:0
                                     typeInfo:[DETypeInfo typeInfoWithType:DEValueType::FLOAT
                                                                   subtype:{DEValueSubtypeFloat::Generic}]
                                 defaultValue:[DEValue valueWithFloat:0]
                                   editorData:[DEPortEditorData defaultEditorData]
                                 loopBehavior:DEPortLoopBehavior::Default
                                virtualPortID:DEIdentifierInvalid] ];
}

- (NSArray<DEPortModel *> *)outputPortsToCreate
{
  return @[ [[DEPortModel alloc] initWithName:NSLocalizedString(@"Output", @"Menu item for adding an input")
                                   identifier:DEIdentifierCreate()
                                          tag:0
                                     typeInfo:[DETypeInfo typeInfoWithType:DEValueType::FLOAT
                                                                   subtype:{DEValueSubtypeFloat::Generic}]
                                 defaultValue:[DEValue valueWithFloat:0]
                                   editorData:[DEPortEditorData defaultEditorData]
                                 loopBehavior:DEPortLoopBehavior::Default
                                virtualPortID:DEIdentifierInvalid] ];
}

@end

@implementation DEComponentPopoverDefaultLayerPortsCreator

- (NSString *)displayName
{
  return NSLocalizedString(@"Add Default Layer Ports", nil);
}

- (NSArray<DEPortModel *> *)inputPortsToCreate
{
  if (diamond::engine::preferences::enableZIndexPort()) {
    return portsFromWirePorts({
      makeEnablePort(),
      makePositionPort(),
      makePositionTypePort(),
      makeZIndexPort(),
      makeAnchorPort(),
      makeSizePort(),
      makeOpacityPort(),
      makeBackgroundColorPort("Background", true),
      makeRadiusPort(),
      makeSmoothCornersPort(),
      makeScalePort(),
      makeRotationPort(),
      makePivotPort(),
    });
  } else {
    return portsFromWirePorts({
      makeEnablePort(),
      makePositionPort(),
      makePositionTypePort(),
      makeAnchorPort(),
      makeSizePort(),
      makeOpacityPort(),
      makeBackgroundColorPort("Background", true),
      makeRadiusPort(),
      makeSmoothCornersPort(),
      makeScalePort(),
      makeRotationPort(),
      makePivotPort(),
    });
  }
}

- (NSArray<DEPortModel *> *)outputPortsToCreate
{
  return @[];
}

@end

@implementation DEComponentPopoverDefaultLayoutPortsCreator

- (NSString *)displayName
{
  return NSLocalizedString(@"Add Default Layout Ports", nil);
}

- (NSArray<DEPortModel *> *)inputPortsToCreate
{
  return portsFromWirePorts({
    makeFlexAlignSelfPort(),
    makeFlexMarginPort(),
  });
}

- (NSArray<DEPortModel *> *)outputPortsToCreate
{
  return @[];
}

@end
