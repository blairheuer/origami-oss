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

#import "DEPasteInfo.h"

#import <Common/DPlatformFileTypes.h>
#import <DEDevice/DEDeviceInfo.h>
#import <DEReportObjC/DEReportObjC.h>
#import <EditorModel/DEInsertionModel.h>
#import <EditorRemodel/DEEditorFocus.h>
#import <Model/DEPatchGraph.h>
#import <Model/DEPatchModel.h>
#import <DiamondPreferences/DEPreferences.h>

@implementation DEPasteInfo

#pragma mark - Constructor

+ (instancetype)pasteInfoFromPasteboard:(NSPasteboard *)pasteboard
                              withFocus:(DEEditorFocus *)focus
                    resourceDestination:(NSURL *)resourceDestination
{
  DEPasteInfo *info = [DEPasteInfo new];
  if (!info) {
    return nil;
  }

  info->_patch = [DEPastePatchInfo pasteInfoFromPasteboard:pasteboard resourceDestination:resourceDestination];
  info->_image = [DEPasteImageInfo pasteInfoFromPasteboard:pasteboard];
  info->_semaphore = [DEPasteSemaphoreInfo pasteInfoFromPasteboard:pasteboard];
  info->_layerStyle = [DEPasteStyleInfo pasteInfoFromPasteboard:pasteboard];
  info->_textInfo = [DEPasteTextInfo pasteInfoFromPasteboard:pasteboard];
  info->_jsPatch = [DEPasteJavaScriptPatchInfo pasteInfoFromPasteboard:pasteboard];

  info->_focus = focus;

  return info;
}

+ (instancetype)pasteInfoFromSemaphoreString:(NSString *)semaphoreString withFocus:(DEEditorFocus *)focus
{
  DEPasteInfo *info = [DEPasteInfo new];
  if (!info) {
    return nil;
  }

  info->_semaphore = [DEPasteSemaphoreInfo pasteInfoFromSemaphoreString:semaphoreString];
  info->_patch = nil;
  info->_image = nil;
  info->_layerStyle = nil;

  info->_focus = focus;

  return info;
}

#pragma mark - Contains Checkers

+ (BOOL)pasteboardContainsUsableData:(NSPasteboard *)pasteboard
{
  return [DEPastePatchInfo pasteboardContainsUsableData:pasteboard] ||
    [DEPasteImageInfo pasteboardContainsUsableData:pasteboard] ||
    [DEPasteSemaphoreInfo pasteboardContainsUsableData:pasteboard] ||
    [DEPasteStyleInfo pasteboardContainsUsableData:pasteboard] ||
    [DEPasteTextInfo pasteboardContainsUsableData:pasteboard];
}

+ (BOOL)pasteboardContainsTextData:(NSPasteboard *)pasteboard
{
  return [DEPasteTextInfo pasteboardContainsUsableData:pasteboard];
}

+ (BOOL)pasteboardContainsJavaScriptPatchData:(NSPasteboard *)pasteboard
{
  return [DEPasteJavaScriptPatchInfo pasteboardContainsUsableData:pasteboard];
}

+ (BOOL)pasteboardContainsPatchData:(NSPasteboard *)pasteboard
{
  return [DEPastePatchInfo pasteboardContainsUsableData:pasteboard];
}

+ (BOOL)pasteboardContainsSemaphoreData:(NSPasteboard *)pasteboard
{
  return [DEPasteSemaphoreInfo pasteboardContainsUsableData:pasteboard];
}

+ (BOOL)pasteboardContainsImageData:(NSPasteboard *)pasteboard
{
  return [DEPasteImageInfo pasteboardContainsUsableData:pasteboard];
}

+ (BOOL)pasteboardContainsLayerStyleData:(NSPasteboard *)pasteboard
{
  return [DEPasteStyleInfo pasteboardContainsUsableData:pasteboard];
}

#pragma mark - Pasted Info Accessors

- (nullable NSString *)text
{
  // Only treat as plain text if no richer payload claimed the pasteboard.
  // This keeps existing patch/image/semaphore/JSON/JS patch paste behavior
  // unchanged.
  if (_patch || _image || _semaphore || _layerStyle || _jsPatch) {
    return nil;
  }
  return _textInfo.text;
}

#pragma mark - Mutations

- (instancetype)pasteInfoWithSemaphore:(DEPasteSemaphoreInfo *)semaphore
{
  DEPasteInfo *info = [DEPasteInfo new];
  if (!info) {
    return nil;
  }

  // copy over
  info->_patch = self->_patch;
  info->_image = self->_image;
  info->_layerStyle = self->_layerStyle;
  info->_textInfo = self->_textInfo;
  info->_jsPatch = self->_jsPatch;
  info->_pastedType = self->_pastedType;
  info->_pastedOriginScale = self->_pastedOriginScale;
  info->_pastedPosition = self->_pastedPosition;
  info->_pastedUsePosition = self->_pastedUsePosition;
  info->_focus = self->_focus;

  // overwrite
  info->_semaphore = semaphore;

  return info;
}

- (instancetype)pasteInfoWithPastedType:(DEPasteType)type
                            originScale:(CGFloat)originScale
                               position:(CGPoint)position
                            usePosition:(BOOL)usePosition
{
  DEPasteInfo *info = [DEPasteInfo new];
  if (!info) {
    return nil;
  }

  // copy over
  info->_patch = self->_patch;
  info->_image = self->_image;
  info->_semaphore = self->_semaphore;
  info->_layerStyle = self->_layerStyle;
  info->_focus = self->_focus;
  info->_textInfo = self->_textInfo;
  info->_jsPatch = self->_jsPatch;

  // overwrite
  info->_pastedType = type;
  info->_pastedOriginScale = originScale;
  info->_pastedPosition = position;
  info->_pastedUsePosition = usePosition;

  return info;
}

#pragma mark - Helpers

+ (NSArray<NSString *> *)validFileExtensionsForMediaPreviewOfType:(DEResourceType)type
{
  switch (type) {
    case DEResourceTypeImage:
      return [DPlatformFileTypes imageTypes];
    case DEResourceTypeVideo:
      return [DPlatformFileTypes videoTypes];
    case DEResourceTypeSound:
      return [DPlatformFileTypes audioTypes];
    case DEResourceTypeDataFile:
      return [DPlatformFileTypes dataTypes];
    case DEResourceTypeKeyframes:
      return [DPlatformFileTypes keyframesTypes];
    case DEResourceTypeLottieAnimation:
      return [DPlatformFileTypes lottieTypes];
    case DEResourceTypeModel3D:
      return [DPlatformFileTypes modelTypes];
    case DEResourceTypeSparkEffect:
    case DEResourceTypeScript:
    case DEResourceTypeUnknown:
      return nil;
    default:
      DE_SWITCH_UNEXPECTED_VALUE_REPORT_AND_ABORT(DEResourceType, type);
  }
}

#pragma mark - Misc

- (id)copyWithZone:(NSZone *)zone
{
  return self;
}

- (NSUInteger)hash
{
  return _patch.hash ^ _semaphore.hash ^ _image.hash ^ _layerStyle.hash ^ _textInfo.hash ^ _jsPatch.hash ^ _pastedType ^
    (NSUInteger)(_pastedOriginScale * 1000.0) ^ (NSUInteger)(_pastedPosition.x * 1000.0) ^
    (NSUInteger)(_pastedPosition.y * 1000.0) ^ _pastedUsePosition ^ _focus.hash;
}

- (BOOL)isEqual:(id)object
{
  if (self == object) {
    return YES;
  }

  return [object isKindOfClass:self.class] && [self isEqualToPasteInfo:object];
}

- (BOOL)isEqualToPasteInfo:(DEPasteInfo *)other
{
  if (self == other) {
    return YES;
  }

  return other && (_patch == other->_patch || [_patch isEqualToPastePatchInfo:other->_patch]) &&
    (_semaphore == other->_semaphore || [_semaphore isEqualToPasteSemaphoreInfo:other->_semaphore]) &&
    (_image == other->_image || [_image isEqualToPasteImageInfo:other->_image]) &&
    (_layerStyle == other->_layerStyle || [_layerStyle isEqualToPasteStyleInfo:other->_layerStyle]) &&
    (_textInfo == other->_textInfo || [_textInfo isEqualToPasteTextInfo:other->_textInfo]) &&
    (_jsPatch == other->_jsPatch || [_jsPatch isEqualToPasteJavaScriptPatchInfo:other->_jsPatch]) &&
    (_pastedType == other->_pastedType) && (_pastedOriginScale == other->_pastedOriginScale) &&
    (CGPointEqualToPoint(_pastedPosition, other->_pastedPosition) && _pastedUsePosition == other->_pastedUsePosition) &&
    (_focus == other->_focus || [_focus isEqual:other->_focus]);
}

@end
