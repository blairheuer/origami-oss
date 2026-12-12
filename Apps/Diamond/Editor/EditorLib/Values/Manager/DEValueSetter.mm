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

#import "DEValueSetter.h"

#import <DEReportObjC/DEReportObjC.h>
#import <Log/DLog.h>
#import <Model/DECanvasStateModel.h>
#import <Model/DELayerPortModel.h>
#import <Model/DEPatchModel.h>
#import <Model/DEPortBindingModel.h>
#import <Model/DEPortBindingReadWriteInfo.h>
#import <Model/DEPortEditorData.h>
#import <Model/DEPortModel.h>
#import <Model/DETypeInfo.h>
#import <Model/DEValue.h>
#import <Model/DEValueType.h>

#import "DEEditorAttributedTextValueHelpers.h"

@implementation DEValueSetter {
  __weak id<DEValueSetterDelegate> _delegate;

  DEPatchModel *_currentContainer;

  // Per-write state
  DEPatchInstance *_patch;
  DEPortModel *_port;
  NSUInteger _component;
  DEPortBindingModel *_bindingModel;
  DEIdentifier _canvasState;
  DEValue *_wholePortValue;
}

+ (DEValueSetter *)setterWithDelegate:(id<DEValueSetterDelegate>)delegate
                           targetPort:(DEPortModel *)port
                                patch:(DEPatchInstance *)patch
                            component:(NSUInteger)component
                       wholePortValue:(DEValue *)wholePortValue
                          canvasState:(DEIdentifier)canvasState
                         bindingModel:(DEPortBindingModel *)binding
{
  DEValueSetter *setter = [[self alloc] init];
  if (!setter) {
    return nil;
  }

  setter->_delegate = delegate;
  setter->_port = port;
  setter->_patch = patch;
  setter->_component = component;
  setter->_canvasState = canvasState;
  setter->_bindingModel = binding;
  setter->_wholePortValue = wholePortValue;

  return setter;
}

- (void)setValue:(DEValue *)value range:(NSRange)range
{
  DEValue *toWrite = value;
  NSMutableDictionary<DEPortModel *, DEValue *> *writtenValues = [NSMutableDictionary dictionary];
  // Do some pre-processing of the value here to ensure it matches what we are expecting to set
  if (_component == NSNotFound) {
    // If our port expects more components then only set the ones specified by the value passed in.
    // This is more common (e.g. setting X and Y but also having a Z component)
    if (DEValueTypeNumberOfComponents(_port.typeInfo.type) > value.numberOfComponents) {
      toWrite = _wholePortValue;
      for (NSUInteger i = 0; i < value.numberOfComponents; i++) {
        toWrite = [toWrite valueBySettingComponent:i toValue:[value valueForComponentIndex:i]];
      }
    } else if (value.numberOfComponents > DEValueTypeNumberOfComponents(_port.typeInfo.type)) {
      // Here we need to pull out the right components for this port
      toWrite = _wholePortValue;
      for (NSUInteger i = 0; i < _wholePortValue.numberOfComponents; i++) {
        toWrite = [toWrite valueBySettingComponent:i toValue:[value valueForComponentIndex:i]];
      }
    }
  } else {
    DEReportMustFixIf(
      value.numberOfComponents > 1,
      @"Trying to set a component value on this port but the value passed in has multiple components - this is likely a bug!");
    // Writing a component so merge the component value into the whole port and apply
    toWrite = [_wholePortValue valueBySettingComponent:_component toValue:value] ?: toWrite;
  }

  if (!_bindingModel) {
    [self _writeValue:toWrite
                range:range
            component:_component
       componentValue:toWrite
                 port:_port
        writtenValues:writtenValues];
  } else {
    // Ok, we have a binding so use the read/write info model to determine what to do
    DEPortBindingReadWriteInfo *infoForState = [_bindingModel readWriteInfoModel];

    if (infoForState == nil) {
      DEReportMustFix(@"Info for state cannot be nil canvasState %llu", _canvasState);
      return;
    }

    // _component only gives us the intent of what we want to set, but we also need to know if the binding we're trying to write to
    // is "whole" or is only a single component.
    BOOL isTheWholePortBinded = (infoForState.allPortsRepresentingLayerPort.count == 1);
    if (_component == NSNotFound) {
      for (NSUInteger i = 0; i < infoForState.allPortsRepresentingLayerPort.count; i++) {
        if ([_bindingModel componentBound:i]) {
          continue;
        }
        const DEPortMapping mapping = [infoForState portMappingForPortsRepresentingLayerPort].at(i);
        [self _writeValue:toWrite
                    range:range
                component:isTheWholePortBinded ? NSNotFound : i
           componentValue:[toWrite valueForComponentIndex:i] ?: toWrite
                     port:mapping.portRepresentingOriginalPort
            writtenValues:writtenValues];
      }
    } else {
      NSUInteger component = isTheWholePortBinded ? 0 : _component;
      const DEPortMapping mapping = [infoForState portMappingForPortsRepresentingLayerPort].at(component);
      [self _writeValue:toWrite
                  range:range
              component:isTheWholePortBinded ? NSNotFound : component
         componentValue:value
                   port:mapping.portRepresentingOriginalPort
          writtenValues:writtenValues];
    }
  }
}

- (void)_writeValue:(DEValue *)nonComponentValue
              range:(NSRange)range
          component:(NSUInteger)component
     componentValue:(DEValue *)componentValue
               port:(DEPortModel *)originalPort
      writtenValues:(NSMutableDictionary<DEPortModel *, DEValue *> *)writtenValues
{
  void (^updatePort)(DEPortModel *, DEValue *) = ^(DEPortModel *originalOrTextAttributesPort, DEValue *portValue) {
    writtenValues[originalOrTextAttributesPort] = portValue;

    [self->_delegate valueSetter:self
                  writePortValue:portValue
                            port:originalOrTextAttributesPort
                           patch:self->_patch
            editingPortComponent:component
                           range:range];
  };

  DEValue *toWrite = component == NSNotFound ? nonComponentValue : componentValue;

  if (originalPort.editorData.hasReference) {
    updateTextAttributeValue(toWrite,
                             originalPort,
                             _patch,
                             range,
                             nil,
                             [_delegate staticPortValues],
                             ^(DEValue *sVal, DEPortModel *sPort, DEPatchInstance *sPatch) {
                               updatePort(sPort, sVal);
                             });
  } else {
    updatePort(originalPort, toWrite);
  }
}

@end
