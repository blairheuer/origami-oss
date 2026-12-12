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

#import <EditorLib/DELayerStyleModel.h>
#import <Model/DECommonPorts.h>
#import <Model/DEPatchModel+Search.h>
#import <Model/DEPortEditorData.h>
#import <Model/DEPortModel.h>
#import <Model/DETextAttributesModel.h>
#import <Model/DETypeInfo+Factories.h>
#import <Model/DEValue.h>

@interface DELayerStyleModelTests : XCTestCase

@end

@implementation DELayerStyleModelTests

using diamond::engine::TextAttributes;

- (void)testEmptyTextAttributes
{
  DETextAttributesModel *textAttributeModel = [DETextAttributesModel modelWithEngineTextAttributes:TextAttributes {}];
  NSDictionary<NSNumber *, DEValue *> *portValues = @{
    @(DELayerPortTag::TextAttributes) : [DEValue valueWithTextAttributes:textAttributeModel],
    @(DELayerPortTag::FontSize) : [DEValue valueWithFloat:14],
    @(DELayerPortTag::FontName) : [DEValue valueWithString:@"Roboto"],
    @(DELayerPortTag::ColorStyle) : [DEValue valueWithString:@"Color Style"],
    @(DELayerPortTag::DesignSystem) : [DEValue valueWithString:@"Design System"],
    @(DELayerPortTag::DesignSystemTextStyle) : [DEValue valueWithString:@"Text Style"],
    @(DELayerPortTag::ForegroundColor) : [DEValue valueWithColor:[NSColor redColor]],
    @(DELayerPortTag::BackgroundColor) : [DEValue valueWithColor:[NSColor blueColor]],
  };

  DEPatchInstance *patchInstance = [self patchWithAllowablePorts:portValues.allKeys];

  DELayerStyleModel *style = [DELayerStyleModel layerStyle:patchInstance portValues:portValues];

  NSLog(@"%@", style.styleValues);

  NSMutableDictionary<NSNumber *, DEValue *> *expectedValues = [portValues mutableCopy];
  [expectedValues removeObjectForKey:@(DELayerPortTag::TextAttributes)];
  XCTAssertTrue([style.styleValues isEqual:expectedValues]);
}

- (void)testNoTextAttributes
{
  NSDictionary<NSNumber *, DEValue *> *portValues = @{
    @(DELayerPortTag::FontSize) : [DEValue valueWithFloat:14],
    @(DELayerPortTag::FontName) : [DEValue valueWithString:@"Roboto"],
    @(DELayerPortTag::ColorStyle) : [DEValue valueWithString:@"Color Style"],
    @(DELayerPortTag::DesignSystem) : [DEValue valueWithString:@"Design System"],
    @(DELayerPortTag::DesignSystemTextStyle) : [DEValue valueWithString:@"Text Style"],
    @(DELayerPortTag::ForegroundColor) : [DEValue valueWithColor:[NSColor redColor]],
    @(DELayerPortTag::BackgroundColor) : [DEValue valueWithColor:[NSColor blueColor]],
  };

  DEPatchInstance *patchInstance = [self patchWithAllowablePorts:portValues.allKeys];

  DELayerStyleModel *style = [DELayerStyleModel layerStyle:patchInstance portValues:portValues];

  XCTAssertTrue([style.styleValues isEqual:portValues]);
}

- (void)testTextAttributesOverride
{
  NSDictionary<NSNumber *, DEValue *> *attributePortValues = @{
    @(DELayerPortTag::FontSize) : [DEValue valueWithFloat:14],
    @(DELayerPortTag::FontName) : [DEValue valueWithString:@"Arial"],
    @(DELayerPortTag::ColorStyle) : [DEValue valueWithString:@"Active"],
    @(DELayerPortTag::DesignSystemTextStyle) : [DEValue valueWithString:@"Header 1"],
    @(DELayerPortTag::ForegroundColor) : [DEValue valueWithColor:[NSColor greenColor]],
    @(DELayerPortTag::Text) : [DEValue valueWithString:@"Text"],
  };

  DETextAttributesModel *textAttributeModel =
    [DETextAttributesModel modelWithTextAttributesValuesByPort:attributePortValues];
  {
    NSDictionary<NSNumber *, DEValue *> *endingAttributePortValues = @{
      @(DELayerPortTag::FontSize) : [DEValue valueWithFloat:12],
      @(DELayerPortTag::FontName) : [DEValue valueWithString:@"Arial MT"],
      @(DELayerPortTag::ColorStyle) : [DEValue valueWithString:@"Inactive"],
      @(DELayerPortTag::DesignSystemTextStyle) : [DEValue valueWithString:@"Body"],
      @(DELayerPortTag::ForegroundColor) : [DEValue valueWithColor:[NSColor blackColor]],
    };
    textAttributeModel = [textAttributeModel attributesByAddingAttributesValuesByPort:endingAttributePortValues
                                                                              onRange:NSMakeRange(1, 2)];
  }

  NSDictionary<NSNumber *, DEValue *> *portValues = @{
    @(DELayerPortTag::TextAttributes) : [DEValue valueWithTextAttributes:textAttributeModel],
    @(DELayerPortTag::FontSize) : [DEValue valueWithFloat:14],
    @(DELayerPortTag::FontName) : [DEValue valueWithString:@"Roboto"],
    @(DELayerPortTag::ColorStyle) : [DEValue valueWithString:@"Color Style"],
    @(DELayerPortTag::DesignSystem) : [DEValue valueWithString:@"Facebook"],
    @(DELayerPortTag::DesignSystemTextStyle) : [DEValue valueWithString:@"Text Style"],
    @(DELayerPortTag::ForegroundColor) : [DEValue valueWithColor:[NSColor redColor]],
  };

  NSMutableArray<NSNumber *> *allowablePorts = [portValues.allKeys mutableCopy];
  [allowablePorts addObject:@(DELayerPortTag::Text)];
  DEPatchInstance *patchInstance = [self patchWithAllowablePorts:allowablePorts];

  DELayerStyleModel *style = [DELayerStyleModel layerStyle:patchInstance portValues:portValues];

  NSMutableDictionary<NSNumber *, DEValue *> *expectedValues = [attributePortValues mutableCopy];
  expectedValues[@(DELayerPortTag::DesignSystem)] = [DEValue valueWithString:@"Facebook"];
  [expectedValues removeObjectForKey:@(DELayerPortTag::Text)];
  XCTAssertTrue([style.styleValues isEqual:expectedValues]);
}

- (DEPatchInstance *)patchWithAllowablePorts:(NSArray<NSNumber *> *)allowablePorts
{
  id patchModel = OCMClassMock([DEBuiltinInstance class]);
  id doAction = [[patchModel stub] andDo:(^(NSInvocation *invocation) {
                                     [invocation retainArguments];
                                     NSUInteger tag;
                                     [invocation getArgument:&tag atIndex:2];
                                     DEPortModel *port = [[DEPortModel alloc]
                                        initWithName:@""
                                          identifier:tag
                                                 tag:tag
                                            typeInfo:[DETypeInfo typeInfoWithType:DEValueType::STRING
                                                                          subtype:DEValueSubtypeFromString(@"String")]
                                        defaultValue:[DEValue valueWithString:@"default"]
                                          editorData:[DEPortEditorData defaultEditorData]
                                        loopBehavior:DEPortLoopBehavior::Default
                                       virtualPortID:DEIdentifierInvalid];
                                     if ([allowablePorts indexOfObject:@(tag)] == NSNotFound) {
                                       port = nil;
                                     }
                                     [invocation setReturnValue:&port];
                                   })];

  [[doAction ignoringNonObjectArgs] findInputPortWithTag:0];

  return patchModel;
}

@end
