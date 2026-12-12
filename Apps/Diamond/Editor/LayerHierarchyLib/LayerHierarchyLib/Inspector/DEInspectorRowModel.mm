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

#import "DEInspectorRowModel.h"

#import <DEReportObjC/DEReportObjC.h>
#import <ModelSupport/DEModelHash.h>

typedef NS_ENUM(NSUInteger, DEInspectorRowModelSubtype) {
  DEInspectorRowModelSubtypePort,
  DEInspectorRowModelSubtypeMultipleSelection,
  DEInspectorRowModelSubtypeCanvasEditorData,
  DEInspectorRowModelSubtypeDecorator,
  DEInspectorRowModelSubtypeShaderCode,
};

NS_ASSUME_NONNULL_BEGIN

@interface DEInspectorRowModel ()
- (instancetype)initWithSubtype:(DEInspectorRowModelSubtype)subtype;
@end

@implementation DEInspectorRowModel {
  DEInspectorRowModelSubtype _subtype;
  DEPortModel *_port_port;
  NSArray<DEPortModel *> *_multipleSelection_ports;
  DEIdentifier _canvasEditorData_artboardIdentifier;
  DECanvasEditorPropertyType _canvasEditorData_canvasEditorProperty;
  DEDecoratorRowType _decorator_decoratorType;
  DEPatchInstance *_shaderCode_patchInstance;
}

+ (instancetype)canvasEditorDataWithArtboardIdentifier:(DEIdentifier)artboardIdentifier
                                  canvasEditorProperty:(DECanvasEditorPropertyType)canvasEditorProperty
{
  DEInspectorRowModel *object = [[self alloc] initWithSubtype:DEInspectorRowModelSubtypeCanvasEditorData];
  object->_canvasEditorData_artboardIdentifier = artboardIdentifier;
  object->_canvasEditorData_canvasEditorProperty = canvasEditorProperty;
  return object;
}

+ (instancetype)decoratorWithDecoratorType:(DEDecoratorRowType)decoratorType
{
  DEInspectorRowModel *object = [[self alloc] initWithSubtype:DEInspectorRowModelSubtypeDecorator];
  object->_decorator_decoratorType = decoratorType;
  return object;
}

+ (instancetype)multipleSelectionWithPorts:(NSArray<DEPortModel *> *)ports
{
  DEReportMustFixIfNil(ports, @"Expected `ports` to be non-nil");
  DEInspectorRowModel *object = [[self alloc] initWithSubtype:DEInspectorRowModelSubtypeMultipleSelection];
  object->_multipleSelection_ports = ports;
  return object;
}

+ (instancetype)portWithPort:(DEPortModel *)port
{
  DEReportMustFixIfNil(port, @"Expected `port` to be non-nil");
  DEInspectorRowModel *object = [[self alloc] initWithSubtype:DEInspectorRowModelSubtypePort];
  object->_port_port = port;
  return object;
}

+ (instancetype)shaderCodeWithPatchInstance:(DEPatchInstance *)patchInstance
{
  DEReportMustFixIfNil(patchInstance, @"Expected `patchInstance` to be non-nil");
  DEInspectorRowModel *object = [[self alloc] initWithSubtype:DEInspectorRowModelSubtypeShaderCode];
  object->_shaderCode_patchInstance = patchInstance;
  return object;
}

- (instancetype)initWithSubtype:(DEInspectorRowModelSubtype)subtype
{
  self = [super init];
  if (self) {
    _subtype = subtype;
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
  if (![object isKindOfClass:[DEInspectorRowModel class]]) {
    return NO;
  }
  DEInspectorRowModel *other = object;
  if (_subtype != other->_subtype) {
    return NO;
  }
  switch (_subtype) {
    case DEInspectorRowModelSubtypePort:
      return DEModelObjectsEqual(_port_port, other->_port_port);
    case DEInspectorRowModelSubtypeMultipleSelection:
      return DEModelObjectsEqual(_multipleSelection_ports, other->_multipleSelection_ports);
    case DEInspectorRowModelSubtypeCanvasEditorData:
      return _canvasEditorData_artboardIdentifier == other->_canvasEditorData_artboardIdentifier &&
        _canvasEditorData_canvasEditorProperty == other->_canvasEditorData_canvasEditorProperty;
    case DEInspectorRowModelSubtypeDecorator:
      return _decorator_decoratorType == other->_decorator_decoratorType;
    case DEInspectorRowModelSubtypeShaderCode:
      return DEModelObjectsEqual(_shaderCode_patchInstance, other->_shaderCode_patchInstance);
    default:
      DEReportMustFix(@"Unknown DEInspectorRowModel subtype: %tu", static_cast<NSUInteger>(_subtype));
      return NO;
  }
}

- (NSUInteger)hash
{
  NSUInteger hash = DEModelHashCombine(0, static_cast<NSUInteger>(_subtype));
  switch (_subtype) {
    case DEInspectorRowModelSubtypePort:
      return DEModelHashCombine(hash, _port_port.hash);
    case DEInspectorRowModelSubtypeMultipleSelection:
      return DEModelHashCombine(hash, _multipleSelection_ports.hash);
    case DEInspectorRowModelSubtypeCanvasEditorData:
      hash = DEModelHashCombine(hash, DEModelHashUInt64(_canvasEditorData_artboardIdentifier));
      return DEModelHashCombine(hash, static_cast<NSUInteger>(_canvasEditorData_canvasEditorProperty));
    case DEInspectorRowModelSubtypeDecorator:
      return DEModelHashCombine(hash, static_cast<NSUInteger>(_decorator_decoratorType));
    case DEInspectorRowModelSubtypeShaderCode:
      return DEModelHashCombine(hash, _shaderCode_patchInstance.hash);
    default:
      DEReportMustFix(@"Unknown DEInspectorRowModel subtype: %tu", static_cast<NSUInteger>(_subtype));
      return hash;
  }
}

- (NSString *)description
{
  switch (_subtype) {
    case DEInspectorRowModelSubtypePort:
      return [NSString stringWithFormat:@"%@ - port \n\t port: %@; \n", [super description], _port_port];
    case DEInspectorRowModelSubtypeMultipleSelection:
      return [NSString
        stringWithFormat:@"%@ - multipleSelection \n\t ports: %@; \n", [super description], _multipleSelection_ports];
    case DEInspectorRowModelSubtypeCanvasEditorData:
      return [NSString
        stringWithFormat:@"%@ - canvasEditorData \n\t artboardIdentifier: %llu; \n\t canvasEditorProperty: %llu; \n",
                         [super description],
                         static_cast<unsigned long long>(_canvasEditorData_artboardIdentifier),
                         static_cast<unsigned long long>(_canvasEditorData_canvasEditorProperty)];
    case DEInspectorRowModelSubtypeDecorator:
      return [NSString stringWithFormat:@"%@ - decorator \n\t decoratorType: %llu; \n",
                                        [super description],
                                        static_cast<unsigned long long>(_decorator_decoratorType)];
    case DEInspectorRowModelSubtypeShaderCode:
      return [NSString
        stringWithFormat:@"%@ - shaderCode \n\t patchInstance: %@; \n", [super description], _shaderCode_patchInstance];
    default:
      DEReportMustFix(@"Unknown DEInspectorRowModel subtype: %tu", static_cast<NSUInteger>(_subtype));
      return [super description];
  }
}

- (void)matchPort:(nullable NS_NOESCAPE DEInspectorRowModelPortMatchHandler)portMatchHandler
  multipleSelection:(nullable NS_NOESCAPE DEInspectorRowModelMultipleSelectionMatchHandler)multipleSelectionMatchHandler
   canvasEditorData:(nullable NS_NOESCAPE DEInspectorRowModelCanvasEditorDataMatchHandler)canvasEditorDataMatchHandler
          decorator:(nullable NS_NOESCAPE DEInspectorRowModelDecoratorMatchHandler)decoratorMatchHandler
         shaderCode:(nullable NS_NOESCAPE DEInspectorRowModelShaderCodeMatchHandler)shaderCodeMatchHandler
{
  switch (_subtype) {
    case DEInspectorRowModelSubtypePort:
      if (portMatchHandler) {
        portMatchHandler(_port_port);
      }
      return;
    case DEInspectorRowModelSubtypeMultipleSelection:
      if (multipleSelectionMatchHandler) {
        multipleSelectionMatchHandler(_multipleSelection_ports);
      }
      return;
    case DEInspectorRowModelSubtypeCanvasEditorData:
      if (canvasEditorDataMatchHandler) {
        canvasEditorDataMatchHandler(_canvasEditorData_artboardIdentifier, _canvasEditorData_canvasEditorProperty);
      }
      return;
    case DEInspectorRowModelSubtypeDecorator:
      if (decoratorMatchHandler) {
        decoratorMatchHandler(_decorator_decoratorType);
      }
      return;
    case DEInspectorRowModelSubtypeShaderCode:
      if (shaderCodeMatchHandler) {
        shaderCodeMatchHandler(_shaderCode_patchInstance);
      }
      return;
    default:
      DEReportMustFix(@"Unknown DEInspectorRowModel subtype: %tu", static_cast<NSUInteger>(_subtype));
      return;
  }
}

@end

NS_ASSUME_NONNULL_END
