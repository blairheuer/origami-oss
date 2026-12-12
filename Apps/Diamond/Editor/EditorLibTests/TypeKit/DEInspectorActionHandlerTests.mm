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

#import <OCMock/OCMock.h>
#import <XCTest/XCTest.h>

#import <ComponentLibraryModel/DESystemInfoModel.h>
#import <ComponentLibraryModel/DESystemSemanticVersionModel.h>
#import <EditorLib/DEColorUsageStyleAndModel.h>
#import <EditorLib/DEEditorControllerInterface.h>
#import <EditorLib/DEModelController.h>
#import <EditorLib/DESharedStyledSystems.h>
#import <EditorLib/DEStyleLibrary.h>
#import <EditorModel/DEModel.h>
#import <EditorUtils/DEUndoManager.h>
#import <EngineBridge/DEEngineBridge.h>
#import <LayerHierarchyLib/DEInspectorActionHandler.h>
#import <LayerHierarchyLib/DEInspectorRowControllers.h>
#import <LayerHierarchyLib/DEInspectorViewController.h>
#import <Model/DComponentReference+Utils.h>
#import <Model/DECanvasStateModel.h>
#import <Model/DECommonPorts.h>
#import <Model/DEInspectorSelection.h>
#import <Model/DEPatchGraph.h>
#import <Model/DEPatchModel+Search.h>
#import <Model/DEPortModel.h>
#import <Model/DETextAttributesModel.h>
#import <Model/DETypeInfo+Factories.h>
#import <Model/DEValue.h>

#import "DEColorKitTestUtils.h"
#import "DETypeKitTestUtils.h"

@interface DEInspectorActionHandlerTests : XCTestCase
@end

@implementation DEInspectorActionHandlerTests {
  DEPatchInstance *_textLayerPatch;
  id _styleLibrary;
}

- (void)setUp
{
  [super setUp];

  id engineBridge = OCMClassMock([DEEngineBridge class]);
  id undoManager = OCMClassMock([DEUndoManager class]);
  _styleLibrary = OCMPartialMock([[DEStyleLibrary alloc] initWithEngineBridge:engineBridge undoManager:undoManager]);

  auto *const semanticVersion = [[DESystemSemanticVersionModel alloc] initWithMajor:1 minor:0 revision:0];
  DESystemInfoModel *systemModel =
    [DESystemInfoModel newWithName:@"Alpha"
               detailedDescription:@"Alpha"
                            author:nil
                   semanticVersion:semanticVersion
                          systemID:@"com.alpha"
                    legacySystemID:nil
                       packageName:@""
                            colors:[DEColorKitTestUtils colorKitModelForTestFile:DEColorKitTestAlphaFile]
                        textStyles:[DETypeKitTestUtils typeKitModelForTestFile:DETypeKitTestAlphaFile]
                 iconImagesByScale:{}
            thumbnailImagesByScale:{}];
  DESharedStyledSystems *sharedSystem = [DESharedStyledSystems new];
  [sharedSystem registerSystem:systemModel];
  [_styleLibrary setSharedStyleSystems:sharedSystem];

  DEPortModel *platformPort = [[DEPortModel alloc] initWithName:@"Platform"
                                                     identifier:DEIdentifierCreate()
                                                            tag:DELayerPortTag::DesignSystemPlatform
                                                       typeInfo:[DETypeInfo typeInfoWithType:DEValueType::STRING]
                                                   defaultValue:[DEValue valueWithString:@""]
                                                     editorData:[DEPortEditorData defaultEditorData]
                                                   loopBehavior:DEPortLoopBehavior::Default
                                                  virtualPortID:DEIdentifierInvalid];

  DEPortModel *designSystemPort = [[DEPortModel alloc] initWithName:@"System"
                                                         identifier:DEIdentifierCreate()
                                                                tag:DELayerPortTag::DesignSystem
                                                           typeInfo:[DETypeInfo typeInfoWithType:DEValueType::STRING]
                                                       defaultValue:[DEValue valueWithString:@""]
                                                         editorData:[DEPortEditorData defaultEditorData]
                                                       loopBehavior:DEPortLoopBehavior::Default
                                                      virtualPortID:DEIdentifierInvalid];

  DEPortModel *textStylePort = [[DEPortModel alloc] initWithName:@"Size"
                                                      identifier:DEIdentifierCreate()
                                                             tag:DELayerPortTag::DesignSystemTextStyle
                                                        typeInfo:[DETypeInfo typeInfoWithType:DEValueType::STRING]
                                                    defaultValue:[DEValue valueWithString:@""]
                                                      editorData:[DEPortEditorData defaultEditorData]
                                                    loopBehavior:DEPortLoopBehavior::Default
                                                   virtualPortID:DEIdentifierInvalid];

  DEPortModel *fontPort = [[DEPortModel alloc] initWithName:@"Font"
                                                 identifier:DEIdentifierCreate()
                                                        tag:DELayerPortTag::FontName
                                                   typeInfo:[DETypeInfo typeInfoWithType:DEValueType::STRING]
                                               defaultValue:[DEValue valueWithString:@""]
                                                 editorData:[DEPortEditorData defaultEditorData]
                                               loopBehavior:DEPortLoopBehavior::Default
                                              virtualPortID:DEIdentifierInvalid];

  DEPortModel *fontSizePort = [[DEPortModel alloc] initWithName:@"Font Size"
                                                     identifier:DEIdentifierCreate()
                                                            tag:DELayerPortTag::FontSize
                                                       typeInfo:[DETypeInfo typeInfoWithType:DEValueType::FLOAT]
                                                   defaultValue:[DEValue valueWithFloat:0]
                                                     editorData:[DEPortEditorData defaultEditorData]
                                                   loopBehavior:DEPortLoopBehavior::Default
                                                  virtualPortID:DEIdentifierInvalid];

  DEPortModel *lineHeightPort = [[DEPortModel alloc] initWithName:@"Line Height"
                                                       identifier:DEIdentifierCreate()
                                                              tag:DELayerPortTag::LineHeight
                                                         typeInfo:[DETypeInfo typeInfoWithType:DEValueType::FLOAT]
                                                     defaultValue:[DEValue valueWithString:@""]
                                                       editorData:[DEPortEditorData defaultEditorData]
                                                     loopBehavior:DEPortLoopBehavior::Default
                                                    virtualPortID:DEIdentifierInvalid];

  DEPortModel *characterSpacingPort = [[DEPortModel alloc] initWithName:@"Character Spacing"
                                                             identifier:DEIdentifierCreate()
                                                                    tag:DELayerPortTag::CharacterSpacing
                                                               typeInfo:[DETypeInfo typeInfoWithType:DEValueType::FLOAT]
                                                           defaultValue:[DEValue valueWithFloat:0]
                                                             editorData:[DEPortEditorData defaultEditorData]
                                                           loopBehavior:DEPortLoopBehavior::Default
                                                          virtualPortID:DEIdentifierInvalid];

  DEPortModel *colorStylePort = [[DEPortModel alloc] initWithName:@"Color"
                                                       identifier:DEIdentifierCreate()
                                                              tag:DELayerPortTag::ColorStyle
                                                         typeInfo:[DETypeInfo typeInfoWithType:DEValueType::STRING]
                                                     defaultValue:[DEValue valueWithString:@""]
                                                       editorData:[DEPortEditorData defaultEditorData]
                                                     loopBehavior:DEPortLoopBehavior::Default
                                                    virtualPortID:DEIdentifierInvalid];

  DEPortModel *colorPort = [[DEPortModel alloc] initWithName:@"Color"
                                                  identifier:DEIdentifierCreate()
                                                         tag:DELayerPortTag::ForegroundColor
                                                    typeInfo:[DETypeInfo typeInfoWithType:DEValueType::VEC4]
                                                defaultValue:[DEValue valueWithString:@""]
                                                  editorData:[DEPortEditorData defaultEditorData]
                                                loopBehavior:DEPortLoopBehavior::Default
                                               virtualPortID:DEIdentifierInvalid];

  NSArray<DEPortModel *> *inputs = @[
    platformPort,
    designSystemPort,
    textStylePort,
    fontPort,
    fontSizePort,
    lineHeightPort,
    characterSpacingPort,
    colorStylePort,
    colorPort
  ];

  _textLayerPatch = [[DEBuiltinInstance alloc] initWithIdentifier:100
                                                          builtin:100
                                                        prototype:@""
                                               componentReference:[DComponentReference emptyBecauseNotAComponent]
                                                             type:DEPatchTypeLayer
                                                             name:@""
                                                           inputs:inputs
                                                          outputs:@[]
                                                       patchGraph:[DEPatchGraph empty]
                                                   layerHierarchy:nil
                                                       editorData:nil
                                              replaceableBuiltins:nil
                                                 isPatchEphemeral:NO];
}

- (DEInspectorActionHandler *)handlerWithEditor:(id)editor selectedTextRange:(NSRange)range
{
  DEPatchInstance *patch = _textLayerPatch;
  folly::F14FastMap<DEIdentifier, DEPortBindingModel *> bindingsByPort;
  folly::F14FastMap<DEIdentifier, DEPatchInstance *> patchesByPortIdentifier;
  for (DEPortModel *port in patch.inputs) {
    patchesByPortIdentifier[port.identifier] = patch;
  }
  return [[DEInspectorActionHandler alloc] initWithEditor:editor
                                                inspector:OCMClassMock([DEInspectorViewController class])
                                             styleLibrary:_styleLibrary
                                         currentContainer:OCMClassMock([DERoot class])
                                       inspectorSelection:[DEInspectorSelection instancesWithLayers:@[]]
                                  patchesByPortIdentifier:patchesByPortIdentifier
                                              canvasState:OCMClassMock([DECanvasStateModel class])
                                        selectedTextRange:range
                                         bindingsByPortID:bindingsByPort];
}

- (void)testOnDesignChange
{
  id<DEEditorControllerInterface> editor = OCMStrictProtocolMock(@protocol(DEEditorControllerInterface));
  OCMStub(editor.modelController).andReturn(OCMClassMock([DEModelController class]));
  id<DEInspectorPortRowController> rowController = OCMStrictProtocolMock(@protocol(DEInspectorPortRowController));
  OCMStub(rowController.ports).andReturn(@[ [_textLayerPatch findInputPortWithTag:DELayerPortTag::DesignSystem] ]);

  NSString *platform = @"iOS";
  NSString *designSystemIdentifier = @"com.alpha";

  OCMExpect([editor setValue:[OCMArg isEqual:[DEValue valueWithString:designSystemIdentifier]]
                     forPort:[_textLayerPatch findInputPortWithTag:DELayerPortTag::DesignSystem].identifier]);

  OCMExpect([editor setValue:[OCMArg isEqual:[DEValue valueWithString:platform]]
                     forPort:[_textLayerPatch findInputPortWithTag:DELayerPortTag::DesignSystemPlatform].identifier]);

  DETextStyleConfigModel *defaultTextModel = [_styleLibrary defaultTextStyleForDesignSystem:designSystemIdentifier
                                                                                forPlatform:platform];

  OCMExpect([editor setValue:[OCMArg isEqual:[DEValue valueWithString:defaultTextModel.identifier]]
                     forPort:[_textLayerPatch findInputPortWithTag:DELayerPortTag::DesignSystemTextStyle].identifier
                     onRange:DEMaxRange]);

  NSString *fontName = [NSString stringWithFormat:@"%@-%@", defaultTextModel.fontName, defaultTextModel.weight];

  OCMExpect([editor setValue:[OCMArg isEqual:[DEValue valueWithString:fontName]]
                     forPort:[_textLayerPatch findInputPortWithTag:DELayerPortTag::FontName].identifier
                     onRange:DEMaxRange]);

  OCMExpect([editor setValue:[OCMArg isEqual:[DEValue valueWithFloat:defaultTextModel.fontSize]]
                     forPort:[_textLayerPatch findInputPortWithTag:DELayerPortTag::FontSize].identifier
                     onRange:DEMaxRange]);

  OCMExpect([editor setValue:[OCMArg isEqual:[DEValue valueWithFloat:defaultTextModel.characterSpacing]]
                     forPort:[_textLayerPatch findInputPortWithTag:DELayerPortTag::CharacterSpacing].identifier
                     onRange:DEMaxRange]);

  OCMExpect([editor setValue:[OCMArg isEqual:[DEValue valueWithFloat:defaultTextModel.lineSpacing]]
                     forPort:[_textLayerPatch findInputPortWithTag:DELayerPortTag::LineHeight].identifier
                     onRange:DEMaxRange]);

  DEColorUsageStyleAndModel *colorStyle = [_styleLibrary defaultColorForTextStyle:defaultTextModel.identifier
                                                                  forDesignSystem:designSystemIdentifier
                                                                      forPlatform:platform];

  OCMExpect([editor setValue:[OCMArg isEqual:[DEValue valueWithString:colorStyle.usageStyle.identifier]]
                     forPort:[_textLayerPatch findInputPortWithTag:DELayerPortTag::ColorStyle].identifier
                     onRange:DEMaxRange]);

  DEValue *color = [DEValue valueWithColor:[NSColor colorWithRed:colorStyle.styleModel.redColor
                                                           green:colorStyle.styleModel.greenColor
                                                            blue:colorStyle.styleModel.blueColor
                                                           alpha:colorStyle.styleModel.alpha]];
  OCMExpect([editor setValue:[OCMArg isEqual:color]
                     forPort:[_textLayerPatch findInputPortWithTag:DELayerPortTag::ForegroundColor].identifier
                     onRange:NSMakeRange(0, NSUIntegerMax)]);

  DEInspectorActionHandler *handler = [self handlerWithEditor:editor selectedTextRange:NSMakeRange(0, 10)];
  [handler onDesignSystemChange:designSystemIdentifier forPlatform:platform rowController:rowController];

  OCMVerifyAll((id)editor);
}

- (void)testOnDesignChangeToCustom
{
  id<DEEditorControllerInterface> editor = OCMStrictProtocolMock(@protocol(DEEditorControllerInterface));
  OCMStub(editor.modelController).andReturn(OCMClassMock([DEModelController class]));
  id<DEInspectorPortRowController> rowController = OCMStrictProtocolMock(@protocol(DEInspectorPortRowController));
  OCMStub(rowController.ports).andReturn(@[ [_textLayerPatch findInputPortWithTag:DELayerPortTag::DesignSystem] ]);

  NSString *platform = @"iOS";
  NSString *designSystemIdentifier = @"";

  OCMExpect([editor setValue:[OCMArg isEqual:[DEValue valueWithString:designSystemIdentifier]]
                     forPort:[_textLayerPatch findInputPortWithTag:DELayerPortTag::DesignSystem].identifier]);

  OCMExpect([editor setValue:[OCMArg isEqual:[DEValue valueWithString:@""]]
                     forPort:[_textLayerPatch findInputPortWithTag:DELayerPortTag::DesignSystemPlatform].identifier]);

  OCMExpect([editor setValue:[OCMArg isEqual:[DEValue valueWithString:@""]]
                     forPort:[_textLayerPatch findInputPortWithTag:DELayerPortTag::DesignSystemTextStyle].identifier]);

  OCMExpect([editor setValue:[OCMArg isEqual:[DEValue valueWithString:@""]]
                     forPort:[_textLayerPatch findInputPortWithTag:DELayerPortTag::ColorStyle].identifier]);

  DEInspectorActionHandler *handler = [self handlerWithEditor:editor selectedTextRange:NSMakeRange(0, 10)];
  [handler onDesignSystemChange:designSystemIdentifier forPlatform:platform rowController:rowController];

  OCMVerifyAll((id)editor);
}

- (void)testOnTextChange
{
  id<DEEditorControllerInterface> editor = OCMStrictProtocolMock(@protocol(DEEditorControllerInterface));
  OCMStub(editor.modelController).andReturn(OCMClassMock([DEModelController class]));
  id<DEInspectorPortRowController> rowController = OCMStrictProtocolMock(@protocol(DEInspectorPortRowController));
  OCMStub(rowController.ports).andReturn(@[ [_textLayerPatch
    findInputPortWithTag:DELayerPortTag::DesignSystemTextStyle] ]);

  NSRange selectedRange = NSMakeRange(5, 8);
  NSString *platform = @"iOS";
  NSString *designSystemIdentifier = @"com.alpha";

  NSArray<DETextStyleModel *> *textStyles = [_styleLibrary textStylesForDesignSystem:designSystemIdentifier
                                                                         forPlatform:platform];
  DETextStyleModel *selectedTextStyle = textStyles[1];
  DETextStyleConfigModel *textConfig = selectedTextStyle.platformStyles[platform];
  DEColorUsageStyleAndModel *colorStyle = [_styleLibrary defaultColorForTextStyle:textConfig.identifier
                                                                  forDesignSystem:designSystemIdentifier
                                                                      forPlatform:platform];

  OCMExpect([editor setValue:[OCMArg isEqual:[DEValue valueWithString:platform]]
                     forPort:[_textLayerPatch findInputPortWithTag:DELayerPortTag::DesignSystemPlatform].identifier]);

  OCMExpect([editor setValue:[OCMArg isEqual:[DEValue valueWithString:textConfig.identifier]]
                     forPort:[_textLayerPatch findInputPortWithTag:DELayerPortTag::DesignSystemTextStyle].identifier
                     onRange:selectedRange]);

  NSString *fontName = [NSString stringWithFormat:@"%@-%@", textConfig.fontName, textConfig.weight];

  OCMExpect([editor setValue:[OCMArg isEqual:[DEValue valueWithString:fontName]]
                     forPort:[_textLayerPatch findInputPortWithTag:DELayerPortTag::FontName].identifier
                     onRange:selectedRange]);

  OCMExpect([editor setValue:[OCMArg isEqual:[DEValue valueWithFloat:textConfig.fontSize]]
                     forPort:[_textLayerPatch findInputPortWithTag:DELayerPortTag::FontSize].identifier
                     onRange:selectedRange]);

  OCMExpect([editor setValue:[OCMArg isEqual:[DEValue valueWithFloat:textConfig.characterSpacing]]
                     forPort:[_textLayerPatch findInputPortWithTag:DELayerPortTag::CharacterSpacing].identifier
                     onRange:selectedRange]);

  OCMExpect([editor setValue:[OCMArg isEqual:[DEValue valueWithFloat:textConfig.lineSpacing]]
                     forPort:[_textLayerPatch findInputPortWithTag:DELayerPortTag::LineHeight].identifier
                     onRange:selectedRange]);

  OCMExpect([editor setValue:[OCMArg isEqual:[DEValue valueWithString:colorStyle.usageStyle.identifier]]
                     forPort:[_textLayerPatch findInputPortWithTag:DELayerPortTag::ColorStyle].identifier
                     onRange:selectedRange]);

  DEValue *color = [DEValue valueWithColor:[NSColor colorWithRed:colorStyle.styleModel.redColor
                                                           green:colorStyle.styleModel.greenColor
                                                            blue:colorStyle.styleModel.blueColor
                                                           alpha:colorStyle.styleModel.alpha]];
  OCMExpect([editor setValue:[OCMArg isEqual:color]
                     forPort:[_textLayerPatch findInputPortWithTag:DELayerPortTag::ForegroundColor].identifier
                     onRange:selectedRange]);

  DEInspectorActionHandler *handler = [self handlerWithEditor:editor selectedTextRange:selectedRange];

  [handler onTextStyleChange:textConfig inDesignSystem:designSystemIdentifier rowController:rowController];

  OCMVerifyAll((id)editor);
}

- (void)testOnColorChange
{
  id editor = OCMProtocolMock(@protocol(DEEditorControllerInterface));
  id<DEInspectorPortRowController> rowController = OCMStrictProtocolMock(@protocol(DEInspectorPortRowController));
  OCMStub(rowController.ports).andReturn(@[ [_textLayerPatch findInputPortWithTag:DELayerPortTag::ColorStyle] ]);

  NSRange selectedRange = NSMakeRange(5, 8);
  NSString *platform = @"iOS";
  NSString *designSystemIdentifier = @"com.alpha";

  NSArray<DETextStyleModel *> *textStyles = [_styleLibrary textStylesForDesignSystem:designSystemIdentifier
                                                                         forPlatform:platform];
  DETextStyleModel *selectedTextStyle = textStyles[1];
  DETextStyleConfigModel *textConfig = selectedTextStyle.platformStyles[platform];
  DEColorUsageStyleAndModel *colorStyle = [_styleLibrary defaultColorForTextStyle:textConfig.identifier
                                                                  forDesignSystem:designSystemIdentifier
                                                                      forPlatform:platform];

  OCMExpect([editor setValue:[OCMArg isEqual:[DEValue valueWithString:colorStyle.usageStyle.identifier]]
                     forPort:[_textLayerPatch findInputPortWithTag:DELayerPortTag::ColorStyle].identifier
                     onRange:selectedRange]);

  DEValue *color = [DEValue valueWithColor:[NSColor colorWithRed:colorStyle.styleModel.redColor
                                                           green:colorStyle.styleModel.greenColor
                                                            blue:colorStyle.styleModel.blueColor
                                                           alpha:colorStyle.styleModel.alpha]];
  OCMExpect([editor setValue:[OCMArg isEqual:color]
                     forPort:[_textLayerPatch findInputPortWithTag:DELayerPortTag::ForegroundColor].identifier
                     onRange:selectedRange]);

  DEInspectorActionHandler *handler = [self handlerWithEditor:editor selectedTextRange:selectedRange];

  [handler onColorStyleChange:colorStyle forPlatform:platform rowController:rowController];

  OCMVerifyAll(editor);
}

@end
