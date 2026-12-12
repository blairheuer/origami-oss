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

#ifndef DE_DECanvasTextEditingController_h
#define DE_DECanvasTextEditingController_h

#import <Cocoa/Cocoa.h>
#import <Utils/DDefines.h>

@protocol DECanvasValues;
@class DECanvasEditingLayerInfo;
@class DECanvasLayerModel;
@class DECanvasStateModel;
@class DEEditorFocus;
@class DEPortModel;
@class DRRenderer;
@protocol DECanvasTextEditingControllerDelegate;

D_FINAL_CLASS
@interface DECanvasTextEditingController : NSObject

D_INIT_AND_NEW_UNAVAILABLE

- (instancetype)initWithLayerModel:(DECanvasLayerModel *)model
                       editingInfo:(DECanvasEditingLayerInfo *)editingInfo
                       canvasState:(DECanvasStateModel *)state
                      canvasValues:(id<DECanvasValues>)canvasValues
                          renderer:(DRRenderer *)renderer
                             point:(NSValue *)pointValue;

// These hooks allow the controller to setup/tear down views
- (void)beginEditing;
- (void)endEditing;

// If the focus changes this method can be used to determine if editing should continue or not
- (BOOL)textEditingShouldEndWithFocusChange:(DEEditorFocus *)focus;

// This should be called whenever the values change so we can re-layout our textview
- (void)updateWithEditingLayerInfo:(DECanvasEditingLayerInfo *)editingInfo;

- (void)portsDidBeginUpdateOnInspector:(NSArray<DEPortModel *> *)ports;
- (void)portsDidEndUpdateOnInspector:(NSArray<DEPortModel *> *)ports;

@property (nonatomic, readonly, copy) DECanvasLayerModel *editingTextModel;

// Outputs
@property (nonatomic, readonly) NSString *text;
@property (nonatomic, readonly) NSRange selectedRange;
@property (nonatomic, readonly) CGRect boundingRect;

@property (nonatomic, weak) id<DECanvasTextEditingControllerDelegate> delegate;

@end

@protocol DECanvasTextEditingControllerDelegate <NSObject>
- (void)endTextEditingController:(DECanvasTextEditingController *)textController;
@end

#endif // DE_DECanvasTextEditingController_h
