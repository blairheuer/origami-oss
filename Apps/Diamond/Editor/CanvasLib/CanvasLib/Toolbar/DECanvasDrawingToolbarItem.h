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

#ifndef DE_DECanvasDrawingToolbarItem_h
#define DE_DECanvasDrawingToolbarItem_h

#import <CanvasLib/DECanvasToolbarItem.h>
#import <Common/DRCursor.h>

@class DECanvasLayerModel;
@class DEValue;

@protocol DECanvasToolRecognizer;

typedef NSDictionary<NSNumber *, DEValue *> * (^DECanvasToolInitialValuesBlock)(DECanvasLayerModel *);

/**
 Defines a toolbar item that can draw or insert a new layer
 */
@interface DECanvasDrawingToolbarItem : NSObject <DECanvasToolbarItem>

+ (instancetype)toolWithLocalizedName:(NSString *)name
                             shortcut:(NSString *)shortcut
                               cursor:(DRCursor *)cursor
                       layerPrototype:(NSString *)layerPrototype
                   initialValuesBlock:(DECanvasToolInitialValuesBlock)initialValuesBlock
                         paletteImage:(NSImage *)paletteImage
                 selectedPaletteImage:(NSImage *)selectedPaletteImage
                        touchBarImage:(NSImage *)touchBarImage
                      sideToolbarIcon:(NSImage *)sideToolbarIcon
                     supportsAutoSize:(BOOL)supportsAutoSize
                           recognizer:(Class<DECanvasToolRecognizer>)recognizerClass;

@property (nonatomic, readonly, copy) DRCursor *cursor;
@property (nonatomic, readonly, copy) NSString *layerPrototype;
@property (nonatomic, readonly, copy) DECanvasToolInitialValuesBlock initialValuesBlock;
@property (nonatomic, readonly, assign) Class<DECanvasToolRecognizer> recognizerClass;
@property (nonatomic, readonly, assign) BOOL supportsAutoSize;

@end

#endif // DE_DECanvasDrawingToolbarItem_h
