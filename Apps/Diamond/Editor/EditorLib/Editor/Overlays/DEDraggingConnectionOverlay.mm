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

#import "DEDraggingConnectionOverlay.h"

#import <DiamondPreferences/DEPreferences.h>
#import <Utils/DSetterDefines.h>
#import <ViewUtils/DEConnectionView.h>

@interface DEDraggingConnectionOverlay ()
@property (nonatomic, strong) DEConnectionView *view;
@end

@implementation DEDraggingConnectionOverlay {
  NSColor *_normalColor;
  NSColor *_validColor;
}

@dynamic view;

- (instancetype)initWithStartPoint:(CGPoint)startPoint
                         lineWidth:(CGFloat)lineWidth
                             color:(NSColor *)color
                        validColor:(NSColor *)validColor
{
  self = [super init];
  if (!self) {
    return nil;
  }

  self.view = [[DEConnectionView alloc] init];
  self.view.connectionStyle = (DEConnectionStyle)DEPreferences.connectionStyle;
  self.view.layer.masksToBounds = NO;
  self.view.points = {startPoint, startPoint};
  self.view.lineWidth = lineWidth;
  self.view.lineColor = color;

  self->_normalColor = color;
  self->_validColor = validColor;

  return self;
}

- (void)setIsValid:(BOOL)isValid
{
  DSetterReturnIfSameValue(_isValid, isValid);
  _isValid = isValid;
  self.view.lineColor = isValid ? _validColor : _normalColor;
}

- (void)updateWithStartPoint:(CGPoint)startPoint
{
  self.view.points = {startPoint, self.view.points.back()};
  self.view.frame = [DEConnectionView frameForConnectionWithPoints:self.view.points lineWidth:self.view.lineWidth];
}

- (void)updateWithEndPoint:(CGPoint)endPoint
{
  self.view.points = {self.view.points.front(), endPoint};
  self.view.frame = [DEConnectionView frameForConnectionWithPoints:self.view.points lineWidth:self.view.lineWidth];
}

@end
