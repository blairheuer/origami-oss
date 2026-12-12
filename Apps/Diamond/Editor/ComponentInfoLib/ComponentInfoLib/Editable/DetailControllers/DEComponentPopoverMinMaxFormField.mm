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

#import "DEComponentPopoverMinMaxFormField.h"

#import <DYDesktop/DYContainerView+Subclass.h>
#import <DYDesktop/DYPushButton.h>
#import <Model/DETypeInfo+Mutations.h>
#import <Model/DETypeInfo+Utils.h>

#import "DEInspectorFieldHostView.h"

@implementation DEComponentPopoverMinMaxFormField {
  DYPushButton *_clearButton;
  DEInspectorFieldHostView *_fieldHostView;
  DETypeInfo *_typeInfo;
  DEValueFormatter *_valueFormatter;
  DYNode *_fieldHostNode;
  void (^_onChangeBlock)(DEValue *value);
}

- (instancetype)initWithFieldType:(DEMinMaxFieldType)fieldType
                         typeInfo:(DETypeInfo *)typeInfo
                   valueFormatter:(nullable DEValueFormatter *)valueFormatter
                         onChange:(void (^)(DEValue *_Nullable value))onChange
{
  self = [super initWithFrame:CGRectZero];
  if (!self) {
    return nil;
  }

  _onChangeBlock = [onChange copy];
  _valueFormatter = valueFormatter;

  // Depending on the type we also want to constrain this.
  // e.g. if this is a "min" field, then we don't want to allow it to be larger than the max constraint
  if (fieldType == DEMinMaxFieldTypeMin) {
    // Don't constrain on min
    _typeInfo = [typeInfo byChangingMinimumValue:nil];
    [self _configureHostViewWithValue:typeInfo.minimumValue];
  } else {
    // Don't constrain on max
    _typeInfo = [typeInfo byChangingMaximumValue:nil];
    [self _configureHostViewWithValue:typeInfo.maximumValue];
  }

  self.root.alignment = DYAlignmentCenter;
  self.root.direction = DYContainerDirectionHorizontal;
  self.root.horizontalSpacing = [DYSpacing Fixed:8.];

  _clearButton = [DYPushButton buttonWithTitle:@"Clear" target:self action:@selector(clearValue:)];
  _clearButton.font = [NSFont systemFontOfSize:NSFont.smallSystemFontSize];
  _clearButton.controlSize = NSControlSizeMini;
  _clearButton.bezelStyle = NSBezelStyleInline;

  DYNode *buttonNode = [DYNode newWithView:_clearButton];
  [self.root addChild:buttonNode];

  return self;
}

- (void)_configureHostViewWithValue:(DEValue *)value
{
  // Remove old field host view, if we are rebuilding this.
  if (_fieldHostView) {
    [self.root removeChild:_fieldHostNode];
    _fieldHostNode = nil;
    _fieldHostView = nil;
  }

  _fieldHostView = [[DEInspectorFieldHostView alloc] initWithTypeInfo:_typeInfo
                                                                value:value
                                                       valueFormatter:_valueFormatter
                                                      resourceManager:nil
                                                     mediaCoordinator:nil
                                                         styleLibrary:nil
                                                             onChange:^(DEValue *_Nullable v) {
                                                               // We provide our own block here so we can ensure to constrain to opposite constraint if needed
                                                               // i.e. min can't be greater than max so if it is we constrain to max and vice versa
                                                               DEValue *constrained =
                                                                 [self->_typeInfo valueAfterConstrainingToMinMax:v];
                                                               if (self->_onChangeBlock) {
                                                                 self->_onChangeBlock(constrained);
                                                               }
                                                               return constrained;
                                                             }];

  _fieldHostNode = [DYNode newWithView:_fieldHostView];
  _fieldHostNode.size = [DYSize W:DYDimension.Grow H:DYDimension.Grow];
  [self.root addChild:_fieldHostNode];
  [self.root setNeedsLayout];
}

- (void)clearValue:(NSButton *)sender
{
  [_fieldHostView setValue:nil];
}

@end
