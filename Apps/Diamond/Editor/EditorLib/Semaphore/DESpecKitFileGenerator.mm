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

#import "DESpecKitFileGenerator.h"

#import <DEDevice/DEDeviceInfo.h>
#import <DEReportObjC/DEReportObjC.h>
#import <EditorLib/DEEditorControllerInterface.h>
#import <EditorLib/DEEditorViewControllerInterface.h>
#import <EditorLib/DESemaphoreWriter.h>
#import <EditorModel/DEInsertionModel.h>
#import <Model/DECanvasStateModel.h>
#import <Model/DEComposition.h>
#import <Model/DEPatchEditorData.h>
#import <DiamondPreferences/DEPreferences.h>
#import <RendererBase/DRImage.h>
#import <Utils/CGGeometry+DAdditions.h>
#import <Utils/DPair.h>
#import <Utils/NSArray+DAdditions.h>
#import <Utils/NSURL+TempDirectory.h>

#import "DEModelController.h"

@implementation DESpecKitFileGenerator

const CGFloat edgePadding = 20; // padding around the outside artboards in the preview image

+ (void)filesWithDesiredFileName:(NSString *)desiredFileName
      selectedArtboardsAndStates:(nullable NSArray<NSNumber *> *)selectedArtboardsAndStates
                editorController:(id<DEEditorViewControllerInterface>)editorController
                        callback:(void (^)(DEPixelcloudFiles *_Nullable specKitFiles))callback
{
  NSMutableArray<NSString *> *artboardOrder = [NSMutableArray new];
  NSMutableArray<NSDictionary<NSString *, id> *> *files = [NSMutableArray new];

  // Export images of all the artboards
  NSURL *tempDir = [NSURL randomTempDirWithError:nil];
  if (!tempDir) {
    callback(nil);
    return;
  }

  // Grab all the canvas states without home, filter if a subset of states specified.
  NSArray<DECanvasStateModel *> *canvasStates = editorController.modelController.composition.canvasStates;
  if (selectedArtboardsAndStates != nil) {
    canvasStates = [canvasStates filter:^BOOL(DECanvasStateModel *canvasState) {
      return [selectedArtboardsAndStates containsObject:@(canvasState.stateID)];
    }];
  }

  // Export images for the canvas states.
  if (![self _exportImagesForCanvasStates:canvasStates
                          outputDirectory:tempDir
                                    scale:editorController.deviceScreenScale
                                    files:files
                            artboardOrder:artboardOrder
                         editorController:editorController]) {
    callback(nil);
    return;
  }

  // Add the semaphore representation of the composition
  desiredFileName = [[desiredFileName stringByDeletingPathExtension] stringByAppendingPathExtension:@"sem.json"];

  [editorController semaphoreWriter:^(DESemaphoreWriter *writer) {
    if (!writer) {
      callback(files);
      return;
    }

    // Filter out unselected artboards and states. Ensure we include the home
    // state as we use that to lookup hierarchies for all artboards
    DESemaphoreWriterCanvasStateFilterBlock filter = ^(DECanvasStateModel *m) {
      return [selectedArtboardsAndStates containsObject:@(m.stateID)];
    };

    [writer semaphoreFileForFocus:nil // Nil focus to get all artboards
                canvasStateFilter:filter
                  desiredFileName:desiredFileName
                       completion:^(NSURL *semaphoreFileURL, NSError *semaphoreError) {
                         if (semaphoreError == nil) {
                           [files addObject:@{
                             @"fileURL" : semaphoreFileURL,
                             @"extra_data" : @ {
                               @"artboardOrder" : artboardOrder,
                               @"isSpeccable" : @YES,
                             },
                           }];
                         }
                         callback(files);
                       }];
  }];
}

+ (BOOL)_exportImagesForCanvasStates:(NSArray<DECanvasStateModel *> *)canvasStates
                     outputDirectory:(NSURL *)outputDirectory
                               scale:(CGFloat)scale
                               files:(NSMutableArray<NSDictionary<NSString *, id> *> *)files
                       artboardOrder:(NSMutableArray<NSString *> *)artboardOrder
                    editorController:(id<DEEditorViewControllerInterface>)editorController
{
  __block NSMutableArray<DPair<DECanvasStateModel *, DRImage *> *> *artboardStatesAndImages = [NSMutableArray new];
  [canvasStates
    enumerateObjectsUsingBlock:^(DECanvasStateModel *_Nonnull canvasState, NSUInteger idx, BOOL *_Nonnull stop) {
      // Generate image URL to store this in.
      NSString *canvasStateIdentifier = [DESemaphoreWriter identifierForCanvasState:canvasState];
      NSString *imageName = [canvasStateIdentifier stringByAppendingPathExtension:@"png"];
      NSURL *imageURL = [outputDirectory URLByAppendingPathComponent:imageName];

      // The layer identifier and patch identifier is the same, so we just need to pass the patch identifier
      const DEIdentifier layerID = canvasState.patchID;

      DRImage *image = [editorController imageFromLayer:layerID scale:scale canvasStateID:DEIdentifierInvalid];
      if (![image saveToURL:imageURL error:nil]) {
        DECReportMustFix(@"Unable to export image for canvas state with layerID %llu.", layerID);
        return; // We cannot add this one, so skip it.
      }
      if (image != nil) {
        [artboardStatesAndImages addObject:[DPair newWithFirst:canvasState second:image]];
      }

      // Add file and add to artboard order.
      [files addObject:@ {
        @"fileURL" : imageURL,
        @"role" : @"",
      }];
      [artboardOrder addObject:canvasStateIdentifier];
    }];

  return [self
    _generateAndUploadCanvasPreviewWithOutputDirectory:outputDirectory
                               artboardStatesAndImages:artboardStatesAndImages
                                                 files:files
                                                 scale:scale
                                      deviceDimensions:editorController.device.defaultInterfaceOrientationScreenSize];
}

+ (CGRect)_calculateCanvasDimensionsWithArtboardStatesAndImages:
            (NSArray<DPair<DECanvasStateModel *, DRImage *> *> *const)artboardStatesAndImages
                                               deviceDimensions:(CGSize)deviceDimensions
{
  __block CGFloat minX = CGFLOAT_MAX;
  __block CGFloat minY = CGFLOAT_MAX;
  __block CGFloat maxX = CGFLOAT_MIN;
  __block CGFloat maxY = CGFLOAT_MIN;

  [artboardStatesAndImages
    enumerateObjectsUsingBlock:^(
      DPair<DECanvasStateModel *, DRImage *> *_Nonnull artboardStateAndImage, NSUInteger idx, BOOL *_Nonnull stop) {
      DECanvasStateModel *canvasState = artboardStateAndImage.first;
      CGSize artboardSize = canvasState.resizableSize;
      // If the resizableSize is {0,0} then we should use the default size that comes from Device Info
      if (CGSizeEqualToSize(artboardSize, CGSizeZero)) {
        artboardSize = deviceDimensions;
      }

      if (canvasState.absolutePosition.x < minX) {
        minX = canvasState.absolutePosition.x;
      }
      if (canvasState.absolutePosition.y < minY) {
        minY = canvasState.absolutePosition.y;
      }

      int maxXBound = canvasState.absolutePosition.x + artboardSize.width;
      if (maxXBound > maxX) {
        maxX = maxXBound;
      }

      int maxYBound = canvasState.absolutePosition.y + artboardSize.height;
      if (maxYBound > maxY) {
        maxY = maxYBound;
      }
    }];

  CGFloat canvasWidth = maxX - minX;
  CGFloat canvasHeight = maxY - minY;
  CGRect canvasDimensions = CGRectMake(minX, minY, canvasWidth + edgePadding * 2, canvasHeight + edgePadding * 2);
  return canvasDimensions;
}

+ (NSImage *)_artboardTitleAsImageForCanvasState:(DECanvasStateModel *)canvasState
{
  NSTextField *artboardTitle = [NSTextField new];
  [artboardTitle setDrawsBackground:NO];
  [artboardTitle setBordered:NO];
  artboardTitle.stringValue = canvasState.name;
  [artboardTitle sizeToFit];

  NSBitmapImageRep *bir = [artboardTitle bitmapImageRepForCachingDisplayInRect:artboardTitle.bounds];
  [bir setSize:NSSizeFromCGSize(artboardTitle.frame.size)];
  [artboardTitle cacheDisplayInRect:artboardTitle.bounds toBitmapImageRep:bir];

  NSImage *titleImage = [[NSImage alloc] initWithSize:NSSizeFromCGSize(artboardTitle.frame.size)];
  [titleImage addRepresentation:bir];

  return titleImage;
}

+ (BOOL)_generateAndUploadCanvasPreviewWithOutputDirectory:(NSURL *const)outputDirectory
                                   artboardStatesAndImages:
                                     (NSArray<DPair<DECanvasStateModel *, DRImage *> *> *const)artboardStatesAndImages
                                                     files:(NSMutableArray<NSDictionary<NSString *, id> *> *)files
                                                     scale:(CGFloat)scale
                                          deviceDimensions:(CGSize)deviceDimensions
{
  CGContextRef context = NULL;
  CGColorSpaceRef colorSpace;

  CGRect canvasDimensions = [self _calculateCanvasDimensionsWithArtboardStatesAndImages:artboardStatesAndImages
                                                                       deviceDimensions:deviceDimensions];

  int pixelsWide = static_cast<size_t>(canvasDimensions.size.width);
  int pixelsHigh = static_cast<size_t>(canvasDimensions.size.height);
  int bitmapBytesPerRow = (pixelsWide * 4);
  colorSpace = [[NSScreen mainScreen] colorSpace].CGColorSpace;

  context = CGBitmapContextCreate(
    NULL, pixelsWide, pixelsHigh, 8, bitmapBytesPerRow, colorSpace, kCGImageAlphaPremultipliedLast);

  if (context == NULL) {
    return NO; // failure
  }

  // Normalize all coordinates to be (0,0) based, rather than wherever they current start on the canvas
  CGFloat xNormalization = -canvasDimensions.origin.x;
  CGFloat yNormalization = canvasDimensions.origin.y + canvasDimensions.size.height;

  [artboardStatesAndImages
    enumerateObjectsUsingBlock:^(
      DPair<DECanvasStateModel *, DRImage *> *_Nonnull artboardStateAndImage, NSUInteger idx, BOOL *_Nonnull stop) {
      DECanvasStateModel *canvasState = artboardStateAndImage.first;
      DRImage *artboardImage = artboardStateAndImage.second;
      const CGSize artboardSize = CGSizeScale(artboardImage.size, 1 / artboardImage.scale);

      CGRect positionForArtboardImage =
        CGRectMake(canvasState.absolutePosition.x + xNormalization + edgePadding,
                   -canvasState.absolutePosition.y - artboardSize.height + yNormalization -
                     edgePadding, // the CG coordinate system is flipped compared to the view
                   artboardSize.width,
                   artboardSize.height);
      CGImageRef artboardImageRef = [artboardImage CGImage];
      CGContextDrawImage(context, positionForArtboardImage, artboardImageRef);

      NSImage *titleImage = [self _artboardTitleAsImageForCanvasState:canvasState];
      CGImageRef titleImageRef = [titleImage CGImageForProposedRect:nil context:nil hints:nil];
      CGRect positionForTitleImage =
        CGRectMake(positionForArtboardImage.origin.x,
                   positionForArtboardImage.origin.y + positionForArtboardImage.size.height,
                   titleImage.size.width,
                   titleImage.size.height);
      CGContextDrawImage(context, positionForTitleImage, titleImageRef);
    }];

  CGContextFlush(context);
  CGImageRef imgRef = CGBitmapContextCreateImage(context);
  DRImage *canvasPreviewImage = [DRImage imageWithCGImage:imgRef scale:scale];
  CGImageRelease(imgRef);
  CGContextRelease(context);

  NSString *imageName = @"Preview.png";
  NSURL *previewImageURL = [outputDirectory URLByAppendingPathComponent:imageName];
  if (![canvasPreviewImage saveToURL:previewImageURL error:nil]) {
    return NO; // failure
  }

  [files addObject:@{
    @"fileURL" : previewImageURL,
    @"role" : @"preview",
  }];

  return YES;
}

@end
