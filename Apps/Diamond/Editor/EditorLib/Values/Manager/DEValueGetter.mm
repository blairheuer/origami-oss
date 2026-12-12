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

#import "DEValueGetter.h"

#import <DEReportObjC/DEReportObjC.h>
#import <Model/DELayerPortModel.h>
#import <Model/DEPatchModel+Search.h>
#import <Model/DEPortBindingModel.h>
#import <Model/DEPortBindingReadWriteInfo.h>
#import <Model/DEPortEditorData.h>
#import <Model/DEPortModel.h>
#import <Model/DETypeInfo.h>
#import <Model/DEValue.h>

@implementation DEValueGetter {
  __weak id<DEValueGetterDataSource> _dataSource;
  DEPortModel *_port;
  DEPatchInstance *_patch;
  NSUInteger _component;
  DEPortBindingModel *_binding;
  DEIdentifier _canvasState;
}

+ (instancetype)getterWithDataSource:(id<DEValueGetterDataSource>)dataSource
                                port:(DEPortModel *)port
                               patch:(DEPatchInstance *)patch
                           component:(NSUInteger)component
                             binding:(nullable DEPortBindingModel *)bindingModel
                         canvasState:(DEIdentifier)canvasState
{
  DEValueGetter *getter = [[self alloc] init];
  if (!getter) {
    return nil;
  }

  getter->_dataSource = dataSource;
  getter->_port = port;
  getter->_patch = patch;
  getter->_component = component;
  getter->_binding = bindingModel;
  getter->_canvasState = canvasState;

  return getter;
}

- (DEValue *)value
{
  DEValue *valueToRead;
  if (!_binding) {
    if (_component == NSNotFound) {
      // Reading from whole port - easy!
      valueToRead = [self _representedValueForPort:_port];
    } else {
      // Reading from a component - also easy. Get the whole port and grab the component
      valueToRead = [[self _representedValueForPort:_port] valueForComponentIndex:_component];
    }
  } else {
    NSArray<DEPortModel *> *ports = [[_binding readWriteInfoModel] allPortsRepresentingLayerPort];
    if (_component == NSNotFound) {
      if (ports.count == 1) {
        // Ok so we have a single port here, so just read that value
        valueToRead = [self _representedValueForPort:ports.firstObject];
      } else {
        // Make sure our port count matches our expected value return type
        DEReportMustFixIfNot(
          DEValueTypeNumberOfComponents(_port.typeInfo.type) == ports.count,
          @"We don't have enough backing ports to represent this type (%@) for port (%@) - this is definitely a bug!",
          _port.typeInfo,
          _port);
        valueToRead = [self _representedValueForPort:_port];
        // Update all component values by reading each port component
        for (NSUInteger i = 0; i < ports.count; i++) {
          DEPortModel *p = ports[i];
          valueToRead = [valueToRead valueBySettingComponent:i toValue:[self _representedValueForPort:p]];
          if (nil == valueToRead) {
            DEReportMustFix(
              @"valueToRead has a different desired type, thus it became nil. This is a bug, please fix it!");
            valueToRead = [self _representedValueForPort:p];
          }
        }
      }
    } else {
      DEReportMustFixIf(ports.count < _component,
                        @"Trying to read component %lu but only found %lu ports backing the layer port %@",
                        _component,
                        ports.count,
                        _port);
      valueToRead = [self _representedValueForPort:ports[_component]];
    }
  }
  return valueToRead;
}

- (DEValue *)_representedValueForPort:(DEPortModel *)port
{
  // If this is the layer port - then we need to look up the reference port if we have one to ensure we read
  // the correct extended values for things like attributed text
  if ([port isEqual:_port] && port.editorData.hasReference) {
    DEPortModel *attributePort = [_patch findInputPortWithTag:port.editorData.referencePortTag];
    if (attributePort) {
      DEValue *attributeValue = [_dataSource valueGetterPortValueForPort:attributePort];
      if (attributeValue) {
        NSArray<DEValue *> *values = [attributeValue.textAttributesValue attributesValueForTag:port.tag
                                                                                       onRange:DEMaxRange
                                                                               shouldClipRange:YES];
        if (values && values.count > 0) {
          return values.firstObject;
        }
      }
    }
  }

  return [_dataSource valueGetterPortValueForPort:port];
}

@end
