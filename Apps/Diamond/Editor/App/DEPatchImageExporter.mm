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

#import "DEPatchImageExporter.h"

#include <cmath>

#import <AppKit/AppKit.h>
#import <EditorLib/DEDefaultPatchViewLayout.h>
#import <EditorLib/DEPatchLibrary.h>
#import <EditorLib/DEPatchLibraryInfo.h>
#import <EditorLib/DEPatchLibraryMain.h>
#import <EditorLib/DEPatchView+Utils.h>
#import <EditorLib/DEPatchViewLayout.h>
#import <EditorLib/DEPatchViewPreviewDelegate.h>
#import <EditorLib/DEPortViewLayout.h>
#import <Engine/core/builtins.h>
#import <EngineBridge/DEBuiltinLibrary.h>
#import <GraphLib/DEPatchView.h>
#import <Model/DEModelWireModel.h>
#import <Model/DEPatchInstance+TypeVariance.h>
#import <Model/DEPatchModel.h>
#import <Model/DEPatchModel+Classifications.h>
#import <Model/DEPortModel.h>
#import <Model/DEValueFormatter.h>
#import <Utils/DESafeAccess.h>

NS_ASSUME_NONNULL_BEGIN

static const CGFloat kImageScale = 4;

// Answered as an editable patch, so hovering shows the port count handle and
// the type caret.
@interface DEPatchImageExportDelegate : DEPatchViewPreviewDelegate
@end

@implementation DEPatchImageExportDelegate

- (BOOL)canEditCurrentContainer
{
  return YES;
}

- (BOOL)hasTypeMenuForNativePath:(DEIdentifier)patch
{
  return [[DEPatchLibrary sharedLibrary] canChangeTypeOfPatch:[self patchLayoutByID:patch].patch];
}

@end

static NSArray<NSNumber *> *pixelRect(CGRect rect, CGFloat scale)
{
  return @[
    @(std::round(rect.origin.x * scale)),
    @(std::round(rect.origin.y * scale)),
    @(std::round(rect.size.width * scale)),
    @(std::round(rect.size.height * scale)),
  ];
}

static NSDictionary<NSString *, id> *
portEntry(DEPatchViewLayout *layout, DEPortViewLayout *portLayout, CGRect canvas, CGFloat scale)
{
  const CGPoint origin = [layout originForPortLayoutInParent:portLayout];
  const CGRect rect = {
    {origin.x - layout.frame.origin.x - canvas.origin.x, origin.y - layout.frame.origin.y - canvas.origin.y},
    portLayout.frame.size,
  };
  NSMutableDictionary<NSString *, id> *entry = [NSMutableDictionary new];
  entry[@"direction"] = portLayout.isInput ? @"input" : @"output";
  if (portLayout.portModel.tag != 0) {
    entry[@"tag"] = [NSString stringWithFormat:@"%llu", static_cast<unsigned long long>(portLayout.portModel.tag)];
  }
  NSString *name = portLayout.attributedName.string ?: portLayout.portModel.name;
  if (name.length > 0) {
    entry[@"name"] = name;
  }
  entry[@"rect"] = pixelRect(rect, scale);
  return entry;
}

static NSDictionary<NSString *, id> *controlEntry(NSString *kind, CGRect rect, CGRect canvas, CGFloat scale)
{
  return @ {
    @"kind" : kind,
    @"rect" : pixelRect(CGRectOffset(rect, -canvas.origin.x, -canvas.origin.y), scale),
  };
}

static BOOL writeFile(NSData *_Nullable data, NSURL *directory, NSString *fileName)
{
  NSURL *url = [directory URLByAppendingPathComponent:fileName];
  return url && [data writeToURL:url atomically:YES];
}

static BOOL writePNG(NSBitmapImageRep *rep, NSURL *directory, NSString *fileName)
{
  return writeFile([rep representationUsingType:NSBitmapImageFileTypePNG properties:@ {}], directory, fileName);
}

// The variant the patch picker inserts: the declared default, else generic
// Number, else the first.
static DEPatchInstance *_Nullable insertedInstance(NSString *prototype)
{
  NSArray<DEPatchLibraryMain *> *mains = [[DEPatchLibrary sharedLibrary] mainsWithPrototype:prototype];
  DEPatchLibraryMain *numberMain = nil;
  for (DEPatchLibraryMain *main in mains) {
    if (main.libraryInfo.isDefaultVariant) {
      return [main newUniqueInstance].instance;
    }
    if (!numberMain && main.libraryInfo.variantType == DEValueType::FLOAT &&
        DEValueSubtypesAreEqual(main.libraryInfo.variantSubType, DEValueSubtype {})) {
      numberMain = main;
    }
  }
  return [numberMain ?: mains.firstObject newUniqueInstance].instance;
}

static BOOL exportPatch(NSString *prototype, NSURL *outputURL, NSAppearance *appearance, CGFloat scale)
{
  DEPatchInstance *patch = insertedInstance(prototype);
  if (!patch) {
    fprintf(stderr, "Error: No library patch for %s\n", prototype.UTF8String);
    return NO;
  }

  DEPatchImageExportDelegate *delegate = [[DEPatchImageExportDelegate alloc] initWithPatch:patch];
  DEPatchViewLayout *layout = [delegate patchLayoutByID:patch.identifier];
  DEPatchView *view = [DEPatchView getViewForPatch:patch
                                          delegate:delegate
                                   modelController:nil
                                    valueFormatter:[DEValueFormatter new]
                                   resourceManager:nil];
  view.appearance = appearance;
  view.contentsScale = scale;
  [view layout];
  // Patch colors are applied in updateLayer, which only a window's display cycle calls.
  [view updateLayer];

  // The port count handle and the type caret only appear while the patch is
  // hovered, and the handle hangs below the patch, so both images share a
  // canvas that holds every control.
  auto *const defaultLayout = DESafeCastToClass(layout, DEDefaultPatchViewLayout);
  const BOOL hasPortCountControl = defaultLayout && (patch.hasInputCountVariance || patch.hasOutputCountVariance);
  const BOOL hasTypeControl = defaultLayout && [[DEPatchLibrary sharedLibrary] canChangeTypeOfPatch:patch];
  CGRect canvas = view.bounds;
  NSMutableArray<NSDictionary<NSString *, id> *> *controls = [NSMutableArray new];
  if (hasPortCountControl) {
    canvas = CGRectUnion(canvas, defaultLayout.variablePortDragBackgroundFrame);
  }
  if (hasTypeControl) {
    canvas = CGRectUnion(canvas, defaultLayout.typeOptionFrame);
  }
  canvas = CGRectIntegral(canvas);
  if (hasPortCountControl) {
    [controls addObject:controlEntry(@"portCount", defaultLayout.variablePortDragBackgroundFrame, canvas, scale)];
  }
  if (hasTypeControl) {
    [controls addObject:controlEntry(@"type", defaultLayout.typeOptionRect, canvas, scale)];
  }

  NSBitmapImageRep *image = [view bitmapImageRepForRect:canvas scale:scale];
  if (!writePNG(image, outputURL, [prototype stringByAppendingString:@".png"])) {
    fprintf(stderr, "Error: Failed to write the image for %s\n", prototype.UTF8String);
    return NO;
  }

  if (controls.count > 0) {
    // Hover over the title, clear of the type caret, so no port or caret tooltip shows.
    const CGRect typeRect = defaultLayout.typeOptionRect;
    const CGPoint hoverPoint = {CGRectGetMinX(typeRect) / 2, CGRectGetMidY(typeRect)};
    NSEvent *hover = [NSEvent mouseEventWithType:NSEventTypeMouseMoved
                                        location:[view convertPoint:hoverPoint toView:nil]
                                   modifierFlags:0
                                       timestamp:0
                                    windowNumber:0
                                         context:nil
                                     eventNumber:0
                                      clickCount:0
                                        pressure:0];
    [view mouseMoved:hover];
    NSBitmapImageRep *hoverImage = [view bitmapImageRepForRect:canvas scale:scale];
    if (!writePNG(hoverImage, outputURL, [prototype stringByAppendingString:@"@hover.png"])) {
      fprintf(stderr, "Error: Failed to write the hover image for %s\n", prototype.UTF8String);
      return NO;
    }
  }

  NSMutableArray<NSDictionary<NSString *, id> *> *ports = [NSMutableArray new];
  for (DEPortViewLayout *portLayout in layout.inputPortLayouts) {
    [ports addObject:portEntry(layout, portLayout, canvas, scale)];
  }
  for (DEPortViewLayout *portLayout in layout.outputPortLayouts) {
    [ports addObject:portEntry(layout, portLayout, canvas, scale)];
  }
  NSDictionary<NSString *, id> *hotspots = @{
    @"width" : @(image.pixelsWide),
    @"height" : @(image.pixelsHigh),
    @"scale" : @(scale),
    @"ports" : ports,
    @"controls" : controls,
  };
  NSData *json = [NSJSONSerialization dataWithJSONObject:hotspots
                                                 options:NSJSONWritingPrettyPrinted | NSJSONWritingSortedKeys
                                                   error:nil];
  if (!writeFile(json, outputURL, [prototype stringByAppendingString:@".json"])) {
    fprintf(stderr, "Error: Failed to write the port rects for %s\n", prototype.UTF8String);
    return NO;
  }
  return YES;
}

NSArray<NSString *> *DEAllExportablePatchPrototypes(void)
{
  NSMutableOrderedSet<NSString *> *prototypes = [NSMutableOrderedSet new];
  for (const auto &patch : diamond::engine::getSharedBuiltinRegistry()->prototypePatches()) {
    if (NSString *prototype = [NSString stringWithUTF8String:patch.prototype.c_str()]) {
      [prototypes addObject:prototype];
    }
  }
  for (DEBuiltin *main in [DEBuiltinLibrary sharedLibrary].builtinMains) {
    const auto patch = diamond::wirePatchFromPatchModel(main);
    if (patch.inputs.empty() && patch.outputs.empty()) {
      continue;
    }
    if (NSString *prototype = [NSString stringWithUTF8String:patch.prototype.c_str()]) {
      [prototypes addObject:prototype];
    }
  }
  // A layer's node carries its whole inspector, so layers are only rendered by name.
  DEPatchLibrary *library = [DEPatchLibrary sharedLibrary];
  [library registerBuiltinsIfNeeded];
  return [prototypes.array
    filteredArrayUsingPredicate:[NSPredicate
                                  predicateWithBlock:^BOOL(NSString *prototype, __unused NSDictionary *bindings) {
                                    return ![[library defaultNewInstanceForPrototype:prototype].instance isLayer];
                                  }]];
}

int DEExportPatchImages(NSArray<NSString *> *prototypes, NSURL *outputURL, BOOL darkAppearance)
{
  NSError *directoryError = nil;
  if (![[NSFileManager defaultManager] createDirectoryAtURL:outputURL
                                withIntermediateDirectories:YES
                                                 attributes:nil
                                                      error:&directoryError]) {
    fprintf(stderr, "Error: Failed to create output directory: %s\n", directoryError.localizedDescription.UTF8String);
    return 1;
  }

  // Views draw through AppKit, which needs the shared application object, but
  // the run loop never starts and nothing reaches the Dock or the screen.
  [NSApplication sharedApplication];
  [NSApp setActivationPolicy:NSApplicationActivationPolicyProhibited];
  NSAppearance *appearance =
    [NSAppearance appearanceNamed:darkAppearance ? NSAppearanceNameDarkAqua : NSAppearanceNameAqua];
  NSApp.appearance = appearance;

  [[DEPatchLibrary sharedLibrary] registerBuiltinsIfNeeded];

  __block NSUInteger failures = 0;
  [appearance performAsCurrentDrawingAppearance:^{
    for (NSString *prototype in prototypes) {
      @autoreleasepool {
        if (!exportPatch(prototype, outputURL, appearance, kImageScale)) {
          failures++;
        }
      }
    }
  }];

  fprintf(stdout,
          "Wrote %lu of %lu patch images to %s\n",
          static_cast<unsigned long>(prototypes.count - failures),
          static_cast<unsigned long>(prototypes.count),
          outputURL.path.UTF8String);
  return failures == 0 ? 0 : 1;
}

NS_ASSUME_NONNULL_END
