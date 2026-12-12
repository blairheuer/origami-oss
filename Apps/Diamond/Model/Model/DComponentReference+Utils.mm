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

#import "DComponentReference+Utils.h"

#import <EngineTypeAdapter/objc_interop.h>
#import <Model/DComponentReference+CustomSources.h>
#import <Model/DComponentReferenceMigrator.h>
#import <Utils/DESafeAccess.h>
#import <diamond/foundation/ComponentReference.h>
#import <diamond/foundation/ComponentReferenceUtils.h>
#import <diamond/uuid/uuid.h>

static NSString *_generateUUID(void)
{
  return diamond::toNSString(diamond::uuid::generate());
}

#pragma mark - DComponentReference

@implementation DComponentReference (Utils)

+ (BOOL)appearsToBeUUID:(NSString *)candidateString
{
  NSRegularExpression *const regex =
    [NSRegularExpression regularExpressionWithPattern:@"^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$"
                                              options:0
                                                error:nil];
  const NSRange matchRange = [regex rangeOfFirstMatchInString:candidateString.lowercaseString
                                                      options:0
                                                        range:NSMakeRange(0, candidateString.length)];
  return matchRange.location != NSNotFound;
}

#pragma mark - Upgrades

- (std::optional<BOOL>)shouldUpgradeToOtherComponentReference:(DComponentReference *)otherComponentReference
{
  // If either component reference is empty, then we have no clue and have to fallback.
  if (self.isEmpty || otherComponentReference.isEmpty) {
    return std::nullopt;
  }

  // This should only be used for external components, so bail if we cannot.
  if (!self.isExternalComponent || !otherComponentReference.isExternalComponent) {
    return std::nullopt;
  }

  // If this is a migrated component reference, then we need to check a bit more.
  if ([self.sourceUUID isEqual:DComponentReferenceMigratedExternalComponentSourceUUID()]) {
    if ([otherComponentReference.sourceUUID isEqual:DComponentReferenceMigratedExternalComponentSourceUUID()]) {
      // If both component references are migrated, then we know that it doesn't need
      // upgrade if the main and version are the same since they are the same migrated copy.
      if ([self.mainUUID isEqual:otherComponentReference.mainUUID] &&
          [self.versionUUID isEqual:otherComponentReference.versionUUID]) {
        return NO;
      } else {
        // Otherwise, we don't know enough about them to know if they need migration.
        return std::nullopt;
      }
    } else if (self.legacyPrototype != nil && otherComponentReference.legacyPrototype != nil &&
               [self.legacyPrototype isEqual:otherComponentReference.legacyPrototype]) {
      // We have legacy prototypes that match, which means that the component in the
      // document was migrated to have this component reference and the library must
      // have been published at a later date to include a component reference, so we
      // know that we want to upgrade to it.
      return YES;
    } else {
      // This is migrated component reference, but we don't match the legacy prototype,
      // so unclear if this can be used, so bail.
      return std::nullopt;
    }
  }

  // If we are here, then we know we have a component reference for both and they both
  // are not the migrated source, so if the source or main are different, then
  // these are different components and we should not upgrade.
  if (![self.sourceUUID isEqual:otherComponentReference.sourceUUID] ||
      ![self.mainUUID isEqual:otherComponentReference.mainUUID]) {
    return NO;
  }

  // Finally, we can trust these and should upgrade if the versions are different!
  return ![self.versionUUID isEqual:otherComponentReference.versionUUID];
}

#pragma mark - Classifications

- (BOOL)isEmpty
{
  return [self toComponentReference].isEmpty();
}

- (BOOL)isValidComponentMainReference
{
  return [self toComponentReference].isValidComponentMainReference();
}

- (BOOL)isDocumentComponentMain
{
  return [self toComponentReference].isDocumentComponentMain();
}

- (BOOL)isDocumentComponentInstance
{
  return [self toComponentReference].isDocumentComponentInstance();
}

- (BOOL)isInstanceForDocumentComponentMain:(DComponentReference *)documentComponentMain
{
  return [self toComponentReference].isInstanceForDocumentComponentMain([documentComponentMain toComponentReference]);
}

- (BOOL)isExternalComponent
{
  return [self toComponentReference].isExternalComponent();
}

- (BOOL)isInstanceForExternalComponentMain:(DComponentReference *)externalComponentMain
{
  return [self toComponentReference].isInstanceForExternalComponentMain([externalComponentMain toComponentReference]);
}

- (BOOL)isSameExternalComponentMain:(DComponentReference *)externalComponentMain
{
  return [self toComponentReference].isSameExternalComponentMain([externalComponentMain toComponentReference]);
}

#pragma mark - Constructors

+ (instancetype)componentReferenceForNewDocumentComponentMain
{
  return [self.class fromComponentReference:diamond::engine::componentReferenceForNewDocumentComponentMain()];
}

#pragma mark - Empty Constructors

+ (instancetype)empty
{
  return [[DComponentReference alloc] initWithMainUUID:[DComponentReferenceMainUUID empty]
                                            sourceUUID:[DComponentReferenceSourceUUID empty]
                                           versionUUID:[DComponentReferenceVersionUUID empty]
                                       legacyPrototype:nil];
}

+ (instancetype)emptyBecauseNotAComponent
{
  return [self empty];
}

+ (instancetype)emptyBecauseNewDocumentComponent
{
  return [self empty];
}

+ (instancetype)emptyForComparingComponentsWithoutReferences
{
  return [self empty];
}

+ (instancetype)emptyForOldExternalComponentThatWillBeAddedOnInsertion
{
  return [self empty];
}

+ (instancetype)emptyButShouldBeComponentMain
{
  return [self empty];
}

+ (instancetype)emptyButShouldBeComponentInstance
{
  return [self empty];
}

+ (instancetype)emptyButNotSureWhatThisShouldBe
{
  return [self empty];
}

#pragma mark - Objective-C/C++ Interoperabilty

- (diamond::engine::ComponentReference)toComponentReference
{
  using diamond::fromNSString;
  using diamond::engine::ComponentReference;
  return ComponentReference(ComponentReference::MainUUID(fromNSString(self.mainUUID.UUID)),
                            ComponentReference::SourceUUID(fromNSString(self.sourceUUID.UUID)),
                            ComponentReference::VersionUUID(fromNSString(self.versionUUID.UUID)),
                            fromNSString(self.legacyPrototype));
}

+ (instancetype)fromComponentReference:(const diamond::engine::ComponentReference &)componentReference
{
  using diamond::toNSString;
  const auto &legacyPrototype = componentReference.legacyPrototype();
  return [[DComponentReference alloc]
    initWithMainUUID:[DComponentReferenceMainUUID newWithUUID:toNSString(componentReference.mainUUID())]
          sourceUUID:[DComponentReferenceSourceUUID newWithUUID:toNSString(componentReference.sourceUUID())]
         versionUUID:[DComponentReferenceVersionUUID newWithUUID:toNSString(componentReference.versionUUID())]
     legacyPrototype:(legacyPrototype.empty() ? nil : toNSString(legacyPrototype))];
}

#pragma mark - JSON/Dictionary Representation

+ (instancetype)fromDictionaryRepresentation:(NSDictionary<NSString *, NSString *> *)dictionaryRepresentation
{
  DComponentReferenceMainUUID *mainUUID = nil;
  if (auto *const mainUUIDString = DESafeString(dictionaryRepresentation[kDComponentReferenceJSONKeyMainUUID]);
      mainUUIDString.length) {
    mainUUID = [DComponentReferenceMainUUID newWithUUID:mainUUIDString];
  } else {
    mainUUID = [DComponentReferenceMainUUID empty];
  }
  DComponentReferenceSourceUUID *sourceUUID = nil;
  if (auto *const sourceUUIDString = DESafeString(dictionaryRepresentation[kDComponentReferenceJSONKeySourceUUID]);
      sourceUUIDString.length) {
    sourceUUID = [DComponentReferenceSourceUUID newWithUUID:sourceUUIDString];
  } else {
    sourceUUID = [DComponentReferenceSourceUUID empty];
  }
  DComponentReferenceVersionUUID *versionUUID = nil;
  if (auto *const versionUUIDString = DESafeString(dictionaryRepresentation[kDComponentReferenceJSONKeyVersionUUID]);
      versionUUIDString.length) {
    versionUUID = [DComponentReferenceVersionUUID newWithUUID:versionUUIDString];
  } else {
    versionUUID = [DComponentReferenceVersionUUID empty];
  }
  NSString *const legacyPrototype = DESafeString(dictionaryRepresentation[kDComponentReferenceJSONKeyLegacyPrototype]);

  return [[DComponentReference alloc] initWithMainUUID:mainUUID
                                            sourceUUID:sourceUUID
                                           versionUUID:versionUUID
                                       legacyPrototype:legacyPrototype];
}

- (NSDictionary<NSString *, NSString *> *)toDictionaryRepresentation
{
  NSMutableDictionary<NSString *, NSString *> *result = [NSMutableDictionary new];
  if (auto *const mainUUID = self.mainUUID; mainUUID.UUID.length) {
    result[kDComponentReferenceJSONKeyMainUUID] = mainUUID.UUID;
  }
  if (auto *const sourceUUID = self.sourceUUID; sourceUUID.UUID.length) {
    result[kDComponentReferenceJSONKeySourceUUID] = sourceUUID.UUID;
  }
  if (auto *const versionUUID = self.versionUUID; versionUUID.UUID.length) {
    result[kDComponentReferenceJSONKeyVersionUUID] = versionUUID.UUID;
  }
  if (NSString *const legacyPrototype = self.legacyPrototype; legacyPrototype.length) {
    result[kDComponentReferenceJSONKeyLegacyPrototype] = legacyPrototype;
  }
  return result.count ? [result copy] : nil;
}

@end

#pragma mark - DComponentReferenceMainUUID

@implementation DComponentReferenceMainUUID (Utils)

+ (instancetype)empty
{
  return [self newWithUUID:@""];
}

- (BOOL)isEmpty
{
  return self.UUID.length == 0;
}

+ (instancetype)generate
{
  return [self newWithUUID:_generateUUID()];
}

+ (instancetype)newWithUUID:(NSString *)UUID
{
  return [[self.class alloc] initWithUUID:UUID];
}

@end

#pragma mark - DComponentReferenceSourceUUID

@implementation DComponentReferenceSourceUUID (Utils)

+ (instancetype)empty
{
  return [self newWithUUID:@""];
}

- (BOOL)isEmpty
{
  return self.UUID.length == 0;
}

+ (instancetype)generate
{
  return [self newWithUUID:_generateUUID()];
}

+ (instancetype)newWithUUID:(NSString *)UUID
{
  return [[self.class alloc] initWithUUID:UUID];
}

@end

#pragma mark - DComponentReferenceVersionUUID

@implementation DComponentReferenceVersionUUID (Utils)

+ (instancetype)empty
{
  return [self newWithUUID:@""];
}

- (BOOL)isEmpty
{
  return self.UUID.length == 0;
}

+ (instancetype)generate
{
  return [self newWithUUID:_generateUUID()];
}

+ (instancetype)newWithUUID:(NSString *)UUID
{
  return [[self.class alloc] initWithUUID:UUID];
}

@end
