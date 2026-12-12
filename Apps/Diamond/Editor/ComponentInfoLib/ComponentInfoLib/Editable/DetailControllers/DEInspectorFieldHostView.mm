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

#import "DEInspectorFieldHostView.h"

#import <Common/DRCursor.h>
#import <DEReportObjC/DEReportObjC.h>
#import <EditorLib/DEEditor.h>
#import <EditorLib/DEExternalMediaCoordinator.h>
#import <EditorLib/DEPasteInfo.h>
#import <EditorLib/DEResourceManager.h>
#import <EditorUtils/DEProspectiveResource.h>
#import <Inspector/DEInspectorRow.h>
#import <Inspector/DEInspectorSectionView.h>
#import <LayerHierarchyLib/DEInspectorRowControllerFactories.h>
#import <LayerHierarchyLib/DEInspectorRowControllers.h>
#import <Model/DEPortEditorData.h>
#import <Model/DEPortModel.h>
#import <Model/DEResourceInfo.h>
#import <Model/DETypeInfo.h>
#import <Model/DEValue.h>
#import <Model/DEValue+DefaultValue.h>
#import <Utils/DESafeAccess.h>

using namespace diamond;

@interface DEInspectorFieldHostView () <DECurrentContainerProvider>
@end

@implementation DEInspectorFieldHostView {
  std::map<inspector::Predicate, inspector::RowControllerFactory> _rowFactories;
  DEInspectorSectionView *_sectionView;
  DETypeInfo *_typeInfo;
  DEResourceManager *_resourceManager;
  NSResponder<DEInspectorPortRowController> *_rowController;
  __weak id<DEExternalMediaCoordinator> _mediaCoordinator;

  DEValue * (^_onChange)(DEValue *_Nullable value);
  BOOL _shouldDeferChanges;
  BOOL _hasDeferredChanges;

  DEIdentifier _portIdentifier;
  DEValue *_currentValue;
}

- (instancetype)initWithTypeInfo:(DETypeInfo *)typeInfo
                           value:(DEValue *)value
                  valueFormatter:(DEValueFormatter *)valueFormatter
                 resourceManager:(DEResourceManager *)resourceManager
                mediaCoordinator:(nullable id<DEExternalMediaCoordinator>)mediaCoordinator
                    styleLibrary:(DEStyleLibrary *)styleLibrary
                        onChange:(DEValue * (^)(DEValue *_Nullable value))onChange
{
  self = [super initWithFrame:CGRectZero];
  if (!self) {
    return nil;
  }

  _onChange = [onChange copy];
  _mediaCoordinator = mediaCoordinator;
  _resourceManager = resourceManager;
  _typeInfo = typeInfo;
  _rowFactories = inspector::rowControllerFactories(self, valueFormatter, resourceManager, styleLibrary);
  _currentValue = value;

  _shouldDeferChanges = NO;
  _hasDeferredChanges = NO;

  // Mount our inspector row
  [self _mountWithValue:value];

  return self;
}

- (void)setValue:(nullable DEValue *)value
{
  [self _markValueChange:value remount:YES];
}

- (void)_mountWithValue:(DEValue *)value
{
  // Create a row controller to edit the type of field we have passed in
  _sectionView = [DEInspectorSectionView new];
  _sectionView.contentInsets = NSEdgeInsetsZero;
  _sectionView.autoresizingMask = NSViewWidthSizable | NSViewHeightSizable;
  _sectionView.hasHeader = NO;
  _sectionView.expanded = YES;

  DEValue *actualValue = value;
  if (actualValue == nil) {
    // Set our internal value to a default if we get a nil value, this allows the value to be set properly
    // when something like a component changes
    _currentValue = [DEValue defaultValueWithType:_typeInfo.type hint:_typeInfo.subtype];
    // DEPortModel expects a non-nil value, so use a fake sentinal value here
    actualValue = [DEValue nullValue];
  }

  // The inspector row controllers expect a port, so we create a fake one with the correct type.
  // This allows us to 'trick' the inspector row controller into rendering the correct type of editor
  _portIdentifier = DEIdentifierCreate();
  DEPortModel *fakePort = [[DEPortModel alloc] initWithName:@"port"
                                                 identifier:_portIdentifier
                                                        tag:0
                                                   typeInfo:_typeInfo
                                               defaultValue:actualValue
                                                 editorData:[DEPortEditorData defaultEditorData]
                                               loopBehavior:DEPortLoopBehavior::Default
                                              virtualPortID:DEIdentifierInvalid];

  for (auto &kv : _rowFactories) {
    const inspector::Predicate &predicate = kv.first;
    if (predicate(fakePort)) {
      const inspector::RowControllerFactory &rowControllerFactory = kv.second;
      _rowController = rowControllerFactory();

      // We might match multiple controllers here but we want to use the first one!
      break;
    }
  }

  // If we did not find a row controller, just don't do anything else to avoid crashing.
  if (!_rowController) {
    DEReportMustFix(@"Attempted to make inspector row for unsupported port value: %@", value);
    return;
  }
  DEInspectorRow *row = DESafeCastToClass(_rowController.row, DEInspectorRow);
  if (!row) {
    DEReportMustFix(@"Wrong type for rowController.row");
    return;
  }

  row.context = DEInspectorRowContextPopover;
  row.supportsPublishing = NO;
  [_sectionView addRow:row];

  _rowController.canPublishPortBindings = NO;
  _rowController.nextResponder = self;
  _rowController.ports = @[ fakePort ];
  [_rowController onPortsChange];

  if ([actualValue isNull]) {
    [_rowController onNullValueChange];
  } else {
    [_rowController onValueChange:actualValue];
  }
  [self addSubview:_sectionView];
}

#pragma mark - Sizing

- (CGSize)autoSize:(CGSize)availableSize
{
  const auto size = [_sectionView sizeThatFits:availableSize];
  // Only size the height.
  return CGSizeMake(availableSize.width, size.height);
}

- (BOOL)hasFixedSize
{
  return NO;
}

- (CGSize)de_sizeThatFits:(CGSize)size
{
  return [_sectionView sizeThatFits:size];
}

#pragma mark - Value Helpers

- (void)_markValueChange:(DEValue *)value
{
  [self _markValueChange:value remount:NO];
}

- (void)_notifyChangedValue:(DEValue *)value
{
  if (_onChange) {
    DEValue *updated = _onChange(value);
    if ([updated isNull]) {
      [_rowController onNullValueChange];
    } else {
      [_rowController onValueChange:updated];
    }
  }
}

- (void)_markValueChange:(DEValue *)value remount:(BOOL)remount
{
  DSetterReturnIfEqualObjects(_currentValue, value);

  _currentValue = value;

  if (_shouldDeferChanges) {
    _hasDeferredChanges = YES;
  } else {
    [self _notifyChangedValue:value];
  }

  if (remount) {
    CGRect frame = _sectionView.frame;
    [_sectionView removeFromSuperview];
    [self _mountWithValue:value];
    _sectionView.frame = frame;
  }
}

- (void)_beginDeferringChanges
{
  DEReportMustFixIf(_shouldDeferChanges, @"Begin deferring changes while already deferring changes.");
  _shouldDeferChanges = YES;
}

- (void)_endDeferringChanges
{
  DEReportMustFixIfNot(_shouldDeferChanges, @"End deferring changes while not deferring changes.");
  _shouldDeferChanges = NO;

  if (_hasDeferredChanges) {
    [self _notifyChangedValue:_currentValue];
    _hasDeferredChanges = NO;
  }
}

#pragma mark - Actions

- (void)onMediaDoubleClickOfType:(DEResourceType)resourceType
                   rowController:(id<DEInspectorPortRowController>)rowController
{
  auto __weak weakSelf = self;
  [_mediaCoordinator showMediaPickerForType:resourceType
                                     window:self.window
                                 completion:^(NSURL *pickedURL) {
                                   if (!pickedURL) {
                                     // Cancelled, bail
                                     return;
                                   }
                                   [weakSelf _updateMediaPortValueWithProspectiveResource:[DEProspectiveResource
                                                                                            resourceWithURL:pickedURL
                                                                                               liveResource:NO]];
                                 }];
}

- (void)_updateMediaPortValueWithProspectiveResource:(DEProspectiveResource *)resource
{
  auto __weak weakSelf = self;
  [_resourceManager resolveProspectiveResources:@[ resource ]
                                     completion:^(NSArray<DEResourceInfo *> *processedResources,
                                                  NSDictionary<NSNumber *, DEValue *> *valuesByOpaque,
                                                  NSArray<DEProspectiveResource *> *failures) {
                                       if (auto strongSelf = weakSelf) {
                                         [strongSelf->_resourceManager
                                           uploadResourcesToEngine:processedResources
                                                        completion:^(NSArray<DEResourceInfo *> *completedResources) {
                                                          dispatch_async(dispatch_get_main_queue(), ^{
                                                            DEResourceInfo *info = completedResources.firstObject;
                                                            [weakSelf _markValueChange:valuesByOpaque[@(info.opaque)]
                                                                               remount:YES];
                                                          });
                                                        }];
                                       }
                                     }];
}

- (void)onDeleteMediaForRowController:(id<DEInspectorPortRowController>)rowController
{
  // Set to the default empty image
  DEValue *emptyImage = [DEValue valueWithImage:DEIdentifierInvalid];
  [self _markValueChange:emptyImage];
  [rowController onValueChange:emptyImage];
}

- (void)onMediaUpdatedWithData:(NSData *)data
                        ofType:(NSString *)type
            sourceResourceInfo:(nullable DEResourceInfo *)sourceResourceInfo
                 rowController:(id<DEInspectorPortRowController>)rowController
{
  NSString *extension = [DEResourceManager extensionForContentType:type];
  NSString *fileName = [@"Paste" stringByAppendingPathExtension:extension];

  const CGFloat originScale = [_mediaCoordinator assumedOriginScaleForImagePasting];
  DEProspectiveResource *resource = [DEProspectiveResource imageResourceWithData:data
                                                                        fileName:fileName
                                                                     originScale:originScale];

  [self _updateMediaPortValueWithProspectiveResource:resource];
}

- (void)onMediaUpdatedWithURL:(NSURL *)URL
           sourceResourceInfo:(nullable DEResourceInfo *)sourceResourceInfo
                rowController:(id<DEInspectorPortRowController>)rowController
{
  DEProspectiveResource *resource = [DEProspectiveResource resourceWithURL:URL liveResource:NO];
  [self _updateMediaPortValueWithProspectiveResource:resource];
}

- (NSArray<NSString *> *)validFileExtensionsForMediaPreviewOfType:(DEResourceType)type
{
  return [DEPasteInfo validFileExtensionsForMediaPreviewOfType:type];
}

- (NSArray<NSString *> *)validPastedDataContentTypesForMediaPreview
{
  return [_mediaCoordinator validPastedDataContentTypes];
}

- (void)onAnchorPointChange:(const CGPoint &)point rowController:(id<DEInspectorPortRowController>)rowController
{
  DEFloatVec2 vec2 = {.x = point.x, .y = point.y};
  DEValue *value = [DEValue valueWithFloatVec2:vec2];
  [self _markValueChange:value];
}

- (void)onColorChange:(NSColor *)color rowController:(id<DEInspectorPortRowController>)rowController
{
  DEValue *value = [DEValue valueWithColor:color];
  [self _markValueChange:value];
}

- (void)onCheckboxChange:(BOOL)selected rowController:(id<DEInspectorPortRowController>)rowController
{
  DEValue *value = [DEValue valueWithBool:selected];
  [self _markValueChange:value];
}

- (void)onLayoutEnabledChange:(BOOL)selected rowController:(id<DEInspectorPortRowController>)rowController
{
  // We don't need special casing here
  [self onCheckboxChange:selected rowController:rowController];
}

- (void)onPulse:(BOOL)selected rowController:(id<DEInspectorPortRowController>)rowController
{
  const auto value = [DEValue valueWithPulse:selected];
  [self _markValueChange:value];
}

- (void)onLayerIDChange:(id)unstructured rowController:(id<DEInspectorPortRowController>)rowController
{
  DEValue *value = [DEValue valueWithUnstructured:unstructured];
  [self _markValueChange:value];
}

- (void)onEnumChange:(NSInteger)value rowController:(id<DEInspectorPortRowController>)rowController
{
  [self _markValueChange:[DEValue valueWithInteger:value]];
}

- (void)onFontNameChange:(NSString *)fontName rowController:(id<DEInspectorPortRowController>)rowController
{
  DEValue *value = [DEValue valueWithString:fontName];
  [self _markValueChange:value];
}

// Called by text-like rows (single value floats, etc).
- (void)onValueChange:(DEValue *)value
        rowController:(id<DEInspectorPortRowController>)rowController
                range:(NSRange)range
{
  [self _markValueChange:value];
}

- (void)onValueChange:(DEValue *)value rowController:(id<DEInspectorPortRowController>)rowController
{
  [self _markValueChange:value];
}

// Called by custom multiple selection controllers
- (void)onValuesChanged:(NSDictionary<NSNumber *, DEValue *> *)values
          rowController:(id<DEInspectorPortRowController>)rowController
{
  DEReportMustFix(@"%@ doesn't support multiple selection so this should never be called!",
                  NSStringFromClass(self.class));
}

// Called by custom selection vector rows
- (void)onValuesChanged:(NSDictionary<NSNumber *, DEValue *> *)values
           subportIndex:(NSUInteger)subportIndex
          rowController:(id<DEInspectorPortRowController>)rowController
{
  // We only support one port here so grabbing the first value out will be correct
  [self _markValueChange:[_currentValue valueBySettingComponent:subportIndex toValue:values[@(_portIdentifier)]]];
}

// Called by vector rows
- (void)onValueChange:(DEValue *)value
         subportIndex:(NSUInteger)subportIndex
        rowController:(id<DEInspectorPortRowController>)rowController
{
  [self _markValueChange:[_currentValue valueBySettingComponent:subportIndex toValue:value]];
}

- (void)onDesignSystemChange:(NSString *)designSystemIdentifier
                 forPlatform:(NSString *)platform
               rowController:(id<DEInspectorPortRowController>)rowController
{
  DEReportMustFix(@"%@ doesn't support design systems so this should never be called!", NSStringFromClass(self.class));
}

- (void)onTextStyleChange:(DETextStyleConfigModel *)textStyleModel
           inDesignSystem:(NSString *)designSystem
            rowController:(id<DEInspectorPortRowController>)rowController
{
  DEReportMustFix(@"%@ doesn't support design systems so this should never be called!", NSStringFromClass(self.class));
}

- (void)onColorStyleChange:(DEColorUsageStyleAndModel *)colorStyleModel
               forPlatform:(NSString *)platform
             rowController:(nonnull id<DEInspectorPortRowController>)rowController
{
  DEReportMustFix(@"%@ doesn't support design systems so this should never be called!", NSStringFromClass(self.class));
}

- (void)valueDidBeginScrubbing
{
  [[DRCursor resizeLeftRightCursor] push];
  [self _beginDeferringChanges];
}

- (void)valueDidEndScrubbing
{
  [DRCursor pop];
  [self _endDeferringChanges];
}

- (void)valueDidEndEditingFromPopover
{
  [DRCursor pop];
  [self _endDeferringChanges];
}

- (void)onBeginEditingForRowController:(id<DEInspectorRowController>)rowController
{
  [self _beginDeferringChanges];
}

- (void)onEndEditingForRowController:(id<DEInspectorRowController>)rowController
{
  [self _endDeferringChanges];
}

- (void)onSizeChanged:(NSDictionary<NSNumber *, DEValue *> *)values
         subportIndex:(NSUInteger)subportIndex
        rowController:(id<DEInspectorPortRowController>)rowController
{
  [self _markValueChange:[_currentValue valueBySettingComponent:subportIndex toValue:values[@(_portIdentifier)]]];
}

#pragma mark - DECurrentContainerProvider

- (nullable DEPatchContainer *)currentContainer
{
  return nil; // We never need the currentContainer here
}

- (nullable DEComposition *)composition
{
  return nil; // We never need the composition here
}

@end
