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

#import "DEStickerSheetComponent.h"

#import <DEView/DEView.h>
#import <Utils/DESafeAccess.h>
#import <ViewUtils/DEControl.h>

/**
 Provides some helper initializers to build up the sticker sheet
 */
@interface DEStickerSheetComponent ()
// Subclasses should call this when copying to ensure all parent properties are copied over
- (instancetype)withModifiedPropertiesFromParent:(DEStickerSheetComponent *)component;
@end

@implementation DEStickerSheetComponent
+ (instancetype)componentWithName:(NSString *)name
                            usage:(DEStickerSheetComponentUsage)usage
                   componentClass:(Class)componentClass
{
  return [self componentWithName:name
                           usage:usage
                   creationBlock:^__kindof NSView *(__unused DEStickerSheetComponent *_) {
                     // This is usually a designated initializer for views, so use this
                     return [[componentClass alloc] initWithFrame:CGRectZero];
                   }];
}

+ (instancetype)componentWithName:(NSString *)name
                            usage:(DEStickerSheetComponentUsage)usage
                    creationBlock:(DEStickerSheetMakeComponent)creationBlock
{
  DEStickerSheetComponent *const component = [[self alloc] init];
  if (component) {
    component->_name = name;
    component->_usage = usage;
    component->_makeComponent = [creationBlock copy];
  }
  return component;
}

- (instancetype)withCustomPreviewSize:(CGSize)customPreviewSize
{
  _customPreviewSize = customPreviewSize;
  return self;
}

- (id)copyWithZone:(NSZone *)zone
{
  return [[DEStickerSheetComponent componentWithName:_name usage:_usage creationBlock:_makeComponent]
    // Call this to ensure other properties from modifiers (e.g -withCustomPreviewSize:) are set
    withModifiedPropertiesFromParent:self];
}

- (instancetype)withModifiedPropertiesFromParent:(DEStickerSheetComponent *)component
{
  return [self withCustomPreviewSize:component->_customPreviewSize];
}

@end

#pragma mark - DEStickerSheetControlComponent

@implementation DEStickerSheetControlComponent {
  Class _componentClass;
  DEControl *_instance;
  DEControlEventCallback _mouseDown;
  DEControlEventCallback _mouseUpInside;
  DEControlEventCallback _mouseUpOutside;
  DEControlEventCallback _keyDown;
  DEControlEventCallback _keyUp;
  DEControlEventCallback _valueChanged;
}

+ (instancetype)componentWithName:(NSString *)name
                            usage:(DEStickerSheetComponentUsage)usage
                   componentClass:(Class)componentClass
                        mouseDown:(DEControlEventCallback)mouseDown
                    mouseUpInside:(DEControlEventCallback)mouseUpInside
                   mouseUpOutside:(DEControlEventCallback)mouseUpOutside
                          keyDown:(DEControlEventCallback)keyDown
                            keyUp:(DEControlEventCallback)keyUp
                     valueChanged:(DEControlEventCallback)valueChanged
{
  DEStickerSheetControlComponent *control = [self
    componentWithName:name
                usage:usage
        creationBlock:^__kindof NSView *(DEStickerSheetControlComponent *componentModel) {
          if (!componentModel->_instance) {
            // Create the instance
            DEControl *const instance = [[componentClass alloc] initWithFrame:CGRectZero];
            if (mouseDown) {
              [instance addTarget:componentModel
                           action:@selector(_handleMouseDown:)
                 forControlEvents:DEControlEventMouseDown];
            }
            if (mouseUpInside) {
              [instance addTarget:componentModel
                           action:@selector(_handleMouseUpInside:)
                 forControlEvents:DEControlEventMouseUpInside];
            }
            if (mouseUpOutside) {
              [instance addTarget:componentModel
                           action:@selector(_handleMouseUpOutside:)
                 forControlEvents:DEControlEventMouseUpOutside];
            }
            if (keyDown) {
              [instance addTarget:componentModel
                           action:@selector(_handleKeyDown:)
                 forControlEvents:DEControlEventKeyDown];
            }
            if (keyUp) {
              [instance addTarget:componentModel action:@selector(_handleKeyUp:) forControlEvents:DEControlEventKeyUp];
            }
            if (valueChanged) {
              [instance addTarget:componentModel
                           action:@selector(_handleValueChanged:)
                 forControlEvents:DEControlEventValueChanged];
            }
            componentModel->_instance = instance;
          }
          return componentModel->_instance;
        }];
  control->_mouseDown = [mouseDown copy];
  control->_mouseUpInside = [mouseUpInside copy];
  control->_mouseUpOutside = [mouseUpOutside copy];
  control->_keyDown = [keyDown copy];
  control->_keyUp = [keyUp copy];
  control->_valueChanged = [valueChanged copy];
  control->_componentClass = componentClass;
  return control;
}

// DEControlEvent handlers
- (void)_handleMouseDown:(DEControl *)sender
{
  DESafeCallBlock(_mouseDown, sender);
}

- (void)_handleMouseUpInside:(DEControl *)sender
{
  DESafeCallBlock(_mouseUpInside, sender);
}

- (void)_handleMouseUpOutside:(DEControl *)sender
{
  DESafeCallBlock(_mouseUpOutside, sender);
}

- (void)_handleKeyDown:(DEControl *)sender
{
  DESafeCallBlock(_keyDown, sender);
}

- (void)_handleKeyUp:(DEControl *)sender
{
  DESafeCallBlock(_keyUp, sender);
}

- (void)_handleValueChanged:(DEControl *)sender
{
  DESafeCallBlock(_valueChanged, sender);
}

- (id)copyWithZone:(NSZone *)zone
{
  return [[DEStickerSheetControlComponent componentWithName:self.name
                                                      usage:self.usage
                                             componentClass:_componentClass
                                                  mouseDown:_mouseDown
                                              mouseUpInside:_mouseUpInside
                                             mouseUpOutside:_mouseUpOutside
                                                    keyDown:_keyDown
                                                      keyUp:_keyUp
                                               valueChanged:_valueChanged] withModifiedPropertiesFromParent:self];
}

@end

#pragma mark - DEStickerSheetColorComponent

@implementation DEStickerSheetColorComponent {
  NSColor *_color;
}

+ (instancetype)componentRepresentingColor:(NSColor *)color named:(NSString *)name
{
  DEStickerSheetColorComponent *const component =
    [self componentWithName:name
                      usage:DEStickerSheetComponentUsageGeneric
              creationBlock:^__kindof NSView *(__kindof DEStickerSheetComponent *_Nonnull componentModel) {
                DEView *const view = [[DEView alloc] initWithFrame:CGRectZero];
                view.backgroundColor = color;
                return view;
              }];
  component->_color = color;
  return component;
}

- (id)copyWithZone:(NSZone *)zone
{
  return [[DEStickerSheetColorComponent componentRepresentingColor:_color
                                                             named:self.name] withModifiedPropertiesFromParent:self];
}

@end
