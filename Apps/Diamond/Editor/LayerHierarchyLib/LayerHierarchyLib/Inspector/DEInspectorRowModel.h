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

#import <Foundation/Foundation.h>

#import <Model/DECanvasEditorPropertyType.h>
#import <Model/DEDecoratorRowType.h>
#import <Model/DEIdentifier.h>
#import <Model/DEPatchModel.h>
#import <Model/DEPortModel.h>
#import <Utils/DDefines.h>

NS_ASSUME_NONNULL_BEGIN

typedef void (^DEInspectorRowModelPortMatchHandler)(DEPortModel *port);
typedef void (^DEInspectorRowModelMultipleSelectionMatchHandler)(NSArray<DEPortModel *> *ports);
typedef void (^DEInspectorRowModelCanvasEditorDataMatchHandler)(DEIdentifier artboardIdentifier,
                                                                DECanvasEditorPropertyType canvasEditorProperty);
typedef void (^DEInspectorRowModelDecoratorMatchHandler)(DEDecoratorRowType decoratorType);
typedef void (^DEInspectorRowModelShaderCodeMatchHandler)(DEPatchInstance *patchInstance);

D_FINAL_CLASS
@interface DEInspectorRowModel : NSObject <NSCopying>

+ (instancetype)canvasEditorDataWithArtboardIdentifier:(DEIdentifier)artboardIdentifier
                                  canvasEditorProperty:(DECanvasEditorPropertyType)canvasEditorProperty
  NS_SWIFT_NAME(canvasEditorData(artboardIdentifier:canvasEditorProperty:));
+ (instancetype)decoratorWithDecoratorType:(DEDecoratorRowType)decoratorType NS_SWIFT_NAME(decorator(decoratorType:));
+ (instancetype)multipleSelectionWithPorts:(NSArray<DEPortModel *> *)ports NS_SWIFT_NAME(multipleSelection(ports:));
+ (instancetype)portWithPort:(DEPortModel *)port NS_SWIFT_NAME(port(port:));
+ (instancetype)shaderCodeWithPatchInstance:(DEPatchInstance *)patchInstance NS_SWIFT_NAME(shaderCode(patchInstance:));

D_INIT_AND_NEW_UNAVAILABLE

- (void)matchPort:(nullable NS_NOESCAPE DEInspectorRowModelPortMatchHandler)portMatchHandler
  multipleSelection:(nullable NS_NOESCAPE DEInspectorRowModelMultipleSelectionMatchHandler)multipleSelectionMatchHandler
   canvasEditorData:(nullable NS_NOESCAPE DEInspectorRowModelCanvasEditorDataMatchHandler)canvasEditorDataMatchHandler
          decorator:(nullable NS_NOESCAPE DEInspectorRowModelDecoratorMatchHandler)decoratorMatchHandler
         shaderCode:(nullable NS_NOESCAPE DEInspectorRowModelShaderCodeMatchHandler)shaderCodeMatchHandler
  NS_SWIFT_NAME(match(port:multipleSelection:canvasEditorData:decorator:shaderCode:));

@end

NS_ASSUME_NONNULL_END
