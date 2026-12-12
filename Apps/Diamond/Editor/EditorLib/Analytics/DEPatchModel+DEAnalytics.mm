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

#import "DEPatchModel+DEAnalytics.h"

#import <DEReportObjC/DEReportObjC.h>
#import <Model/DComponentReference+CustomSources.h>
#import <Model/DComponentReference+Utils.h>
#import <Model/DEPatchEditorData.h>
#import <Model/DEPortBindingsState.h>

NS_INLINE void _addComponentReference(DComponentReference *_Nullable const componentReference,
                                      NSMutableDictionary<NSString *, id> *const info,
                                      NSString *const prefix = nil)
{
  // Skip if no component reference, it is empty, or the source is the migration source.
  // We skip the migration source because (1) we won't have it on insertions only deletions
  // as it is only added after inserted and (2) these only make sense locally for this file
  // and not not globally for analytics.
  if (!componentReference || componentReference.isEmpty ||
      [componentReference.sourceUUID isEqual:DComponentReferenceMigratedExternalComponentSourceUUID()]) {
    return;
  }

  [info setObject:(componentReference.mainUUID.UUID ?: @"")
           forKey:[NSString stringWithFormat:@"%@%@", prefix, @"component_reference_main_uuid"]];
  [info setObject:(componentReference.sourceUUID.UUID ?: @"")
           forKey:[NSString stringWithFormat:@"%@%@", prefix, @"component_reference_source_uuid"]];
  [info setObject:(componentReference.versionUUID.UUID ?: @"")
           forKey:[NSString stringWithFormat:@"%@%@", prefix, @"component_reference_version_uuid"]];
}

@implementation DEPatchInstance (DEAnalytics)

- (NSString *)_deletionSourceToString:(DEPatchDeletionSource)source
{
  switch (source) {
    case DEPatchDeletionSourceUserDeleted:
      return @"User Deleted";
    case DEPatchDeletionSourceUndoRedo:
      return @"Undo/Redo";
    default:
      DE_SWITCH_UNEXPECTED_VALUE_REPORT_AND_ABORT(DEPatchDeletionSource, source);
  }
}

- (NSString *)_insertionSourceToString:(DEPatchInsertionSource)source
{
  switch (source) {
    case DEPatchInsertionSourcePopover:
      return @"Popover";
    case DEPatchInsertionSourcePopoverReplace:
      return @"Popover (Replace)";
    case DEPatchInsertionSourcePaste:
      return @"Paste";
    case DEPatchInsertionSourceKeyboardShortcut:
      return @"Keyboard Shortcut";
    case DEPatchInsertionSourceDuplicate:
      return @"Duplicate (Option-Drag)";
    case DEPatchInsertionSourceToolbarMenu:
      return @"Toolbar Menu";
    case DEPatchInsertionSourceGenerated:
      return @"Generated";
    case DEPatchInsertionSourceUndoRedo:
      return @"Undo/Redo";
    default:
      DE_SWITCH_UNEXPECTED_VALUE_REPORT_AND_ABORT(DEPatchInsertionSource, source);
  }
}

- (NSDictionary<NSString *, id> *)analyticsInfo
{
  NSMutableDictionary *info = [NSMutableDictionary dictionary];
  info[@"prototype"] = self.prototype ?: @"";
  _addComponentReference(self.componentReference, info);
  info[@"name"] = self.name ?: @"";
  info[@"type"] = self.type == DEPatchTypeLayer ? @"Layer" : @"Patch";
  info[@"unlinked_prototype"] = self.editorData.unlinkedPrototype ?: @"";
  _addComponentReference(self.editorData.unlinkedComponentReferences.firstObject, info, @"unlinked_");
  return [info copy];
}

- (NSDictionary<NSString *, id> *)analyticsInfoWithInsertionSource:(DEPatchInsertionSource)source
{
  NSMutableDictionary *info = [self.analyticsInfo mutableCopy];
  info[@"source"] = [self _insertionSourceToString:source];
  return [info copy];
}

- (NSDictionary<NSString *, id> *)analyticsInfoWithBindingsState:(DEPortBindingsState *)bindingsState
{
  DEReportMustFixIfNot(self.type == DEPatchTypeLayer, @"Only makes sense for layer patches");
  NSMutableDictionary *info = [self.analyticsInfo mutableCopy];
  info[@"is_connected"] = @([bindingsState bindingsForLayerPatch:self.identifier].count > 0);
  return [info copy];
}

- (NSDictionary<NSString *, id> *)analyticsInfoForReplaceWith:(DEPatchInstance *)toPatch
                                          brokeAnyConnections:(BOOL)brokeAnyConnections
                                              replacementType:(NSString *)replacementType
{
  NSMutableDictionary<NSString *, id> *const info = [NSMutableDictionary new];
  info[@"patch_replace_from"] = self.prototype;
  _addComponentReference(self.componentReference, info, @"patch_replace_from_");
  info[@"patch_replace_to"] = toPatch.prototype;
  _addComponentReference(toPatch.componentReference, info, @"patch_replace_to_");
  info[@"patch_replace_broken_connections"] = @(brokeAnyConnections);
  info[@"patch_replace_type"] = replacementType;
  return [info copy];
}

- (DEIdentifier)analyticsIdentifier
{
  return self.identifier;
}

- (NSString *)analyticsPatchInstancePrototype
{
  return self.prototype ?: @"";
}

- (NSString *)analyticsPatchInstanceName
{
  return self.name ?: @"";
}

- (NSString *)analyticsPatchInstanceType
{
  return self.type == DEPatchTypeLayer ? @"Layer" : @"Patch";
}

- (NSString *)analyticsPatchInstanceUnlinkedPrototype
{
  return self.editorData.unlinkedPrototype ?: @"";
}

- (NSString *)analyticsPatchInstanceInsertionSource:(DEPatchInsertionSource)source
{
  return [self _insertionSourceToString:source];
}

- (NSString *)analyticsPatchInstanceDeletionSource:(DEPatchDeletionSource)source
{
  return [self _deletionSourceToString:source];
}

- (BOOL)analyticsPatchInstanceIsConnected:(DEPortBindingsState *)bindingsState
{
  return [bindingsState bindingsForLayerPatch:self.identifier].count > 0;
}

@end

@implementation DEPatchContainer (DEAnalytics)

- (NSDictionary<NSString *, id> *)analyticsInfo
{
  NSMutableDictionary *info = [NSMutableDictionary dictionary];
  info[@"prototype"] = self.prototype ?: @"";
  _addComponentReference(self.componentReference, info);
  info[@"name"] = self.name ?: @"";
  info[@"type"] = self.type == DEPatchTypeLayer ? @"Layer" : @"Patch";
  info[@"unlinked_prototype"] = self.editorData.unlinkedPrototype ?: @"";
  _addComponentReference(self.editorData.unlinkedComponentReferences.firstObject, info, @"unlinked_");
  return [info copy];
}

- (NSString *)analyticsPatchContainerPrototype
{
  return self.prototype ?: @"";
}

- (NSString *)analyticsPatchContainerName
{
  return self.name ?: @"";
}

- (NSString *)analyticsPatchContainerType
{
  return self.type == DEPatchTypeLayer ? @"Layer" : @"Patch";
}

- (NSString *)analyticsPatchContainerUnlinkedPrototype
{
  return self.editorData.unlinkedPrototype ?: @"";
}

@end
