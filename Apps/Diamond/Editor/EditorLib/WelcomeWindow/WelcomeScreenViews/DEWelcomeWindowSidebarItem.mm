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

#import "DEWelcomeWindowSidebarItem.h"

#import <DEReportObjC/DEReportObjC.h>
#import <ModelSupport/DEModelHash.h>

typedef NS_ENUM(NSUInteger, DEWelcomeWindowSidebarItemSubtype) {
  DEWelcomeWindowSidebarItemSubtypeTemplate,
  DEWelcomeWindowSidebarItemSubtypeFile,
  DEWelcomeWindowSidebarItemSubtypeTab,
};

NS_ASSUME_NONNULL_BEGIN

@interface DEWelcomeWindowSidebarItem ()
- (instancetype)initWithSubtype:(DEWelcomeWindowSidebarItemSubtype)subtype;
@end

@implementation DEWelcomeWindowSidebarItem {
  DEWelcomeWindowSidebarItemSubtype _subtype;
  NSImage *_template_icon;
  NSString *_template_title;
  NSString *_template_subtitle;
  NSString *_template_key;
  NSImage *_file_icon;
  NSString *_file_title;
  NSString *_file_subtitle;
  NSURL *_file_url;
  NSImage *_tab_icon;
  NSString *_tab_title;
  NSInteger _tab_index;
  BOOL _tab_current;
}

+ (instancetype)fileWithIcon:(NSImage *)icon title:(NSString *)title subtitle:(NSString *)subtitle url:(NSURL *)url
{
  DEReportMustFixIfNil(icon, @"Expected `icon` to be non-nil");
  DEReportMustFixIfNil(title, @"Expected `title` to be non-nil");
  DEReportMustFixIfNil(subtitle, @"Expected `subtitle` to be non-nil");
  DEReportMustFixIfNil(url, @"Expected `url` to be non-nil");
  DEWelcomeWindowSidebarItem *object = [[self alloc] initWithSubtype:DEWelcomeWindowSidebarItemSubtypeFile];
  object->_file_icon = icon;
  object->_file_title = title;
  object->_file_subtitle = subtitle;
  object->_file_url = url;
  return object;
}

+ (instancetype)tabWithIcon:(NSImage *)icon title:(NSString *)title index:(NSInteger)index current:(BOOL)current
{
  DEReportMustFixIfNil(icon, @"Expected `icon` to be non-nil");
  DEReportMustFixIfNil(title, @"Expected `title` to be non-nil");
  DEWelcomeWindowSidebarItem *object = [[self alloc] initWithSubtype:DEWelcomeWindowSidebarItemSubtypeTab];
  object->_tab_icon = icon;
  object->_tab_title = title;
  object->_tab_index = index;
  object->_tab_current = current;
  return object;
}

+ (instancetype)templateWithIcon:(NSImage *)icon
                           title:(NSString *)title
                        subtitle:(NSString *)subtitle
                             key:(NSString *)key
{
  DEReportMustFixIfNil(icon, @"Expected `icon` to be non-nil");
  DEReportMustFixIfNil(title, @"Expected `title` to be non-nil");
  DEReportMustFixIfNil(subtitle, @"Expected `subtitle` to be non-nil");
  DEReportMustFixIfNil(key, @"Expected `key` to be non-nil");
  DEWelcomeWindowSidebarItem *object = [[self alloc] initWithSubtype:DEWelcomeWindowSidebarItemSubtypeTemplate];
  object->_template_icon = icon;
  object->_template_title = title;
  object->_template_subtitle = subtitle;
  object->_template_key = key;
  return object;
}

- (instancetype)initWithSubtype:(DEWelcomeWindowSidebarItemSubtype)subtype
{
  self = [super init];
  if (self) {
    _subtype = subtype;
  }
  return self;
}

- (id)copyWithZone:(nullable NSZone *)zone
{
  return self;
}

- (BOOL)isEqual:(id)object
{
  if (self == object) {
    return YES;
  }
  if (![object isKindOfClass:[DEWelcomeWindowSidebarItem class]]) {
    return NO;
  }
  DEWelcomeWindowSidebarItem *other = object;
  if (_subtype != other->_subtype) {
    return NO;
  }
  switch (_subtype) {
    case DEWelcomeWindowSidebarItemSubtypeTemplate:
      return DEModelObjectsEqual(_template_icon, other->_template_icon) &&
        DEModelObjectsEqual(_template_title, other->_template_title) &&
        DEModelObjectsEqual(_template_subtitle, other->_template_subtitle) &&
        DEModelObjectsEqual(_template_key, other->_template_key);
    case DEWelcomeWindowSidebarItemSubtypeFile:
      return DEModelObjectsEqual(_file_icon, other->_file_icon) &&
        DEModelObjectsEqual(_file_title, other->_file_title) &&
        DEModelObjectsEqual(_file_subtitle, other->_file_subtitle) && DEModelObjectsEqual(_file_url, other->_file_url);
    case DEWelcomeWindowSidebarItemSubtypeTab:
      return DEModelObjectsEqual(_tab_icon, other->_tab_icon) && DEModelObjectsEqual(_tab_title, other->_tab_title) &&
        _tab_index == other->_tab_index && _tab_current == other->_tab_current;
    default:
      DEReportMustFix(@"Unknown DEWelcomeWindowSidebarItem subtype: %tu", static_cast<NSUInteger>(_subtype));
      return NO;
  }
}

- (NSUInteger)hash
{
  NSUInteger hash = DEModelHashCombine(0, static_cast<NSUInteger>(_subtype));
  switch (_subtype) {
    case DEWelcomeWindowSidebarItemSubtypeTemplate:
      hash = DEModelHashCombine(hash, _template_icon.hash);
      hash = DEModelHashCombine(hash, _template_title.hash);
      hash = DEModelHashCombine(hash, _template_subtitle.hash);
      return DEModelHashCombine(hash, _template_key.hash);
    case DEWelcomeWindowSidebarItemSubtypeFile:
      hash = DEModelHashCombine(hash, _file_icon.hash);
      hash = DEModelHashCombine(hash, _file_title.hash);
      hash = DEModelHashCombine(hash, _file_subtitle.hash);
      return DEModelHashCombine(hash, _file_url.hash);
    case DEWelcomeWindowSidebarItemSubtypeTab:
      hash = DEModelHashCombine(hash, _tab_icon.hash);
      hash = DEModelHashCombine(hash, _tab_title.hash);
      hash = DEModelHashCombine(hash, static_cast<NSUInteger>(_tab_index));
      return DEModelHashCombine(hash, static_cast<NSUInteger>(_tab_current));
    default:
      DEReportMustFix(@"Unknown DEWelcomeWindowSidebarItem subtype: %tu", static_cast<NSUInteger>(_subtype));
      return hash;
  }
}

- (NSString *)description
{
  switch (_subtype) {
    case DEWelcomeWindowSidebarItemSubtypeTemplate:
      return
        [NSString stringWithFormat:@"%@ - template \n\t icon: %@; \n\t title: %@; \n\t subtitle: %@; \n\t key: %@; \n",
                                   [super description],
                                   _template_icon,
                                   _template_title,
                                   _template_subtitle,
                                   _template_key];
    case DEWelcomeWindowSidebarItemSubtypeFile:
      return [NSString stringWithFormat:@"%@ - file \n\t icon: %@; \n\t title: %@; \n\t subtitle: %@; \n\t url: %@; \n",
                                        [super description],
                                        _file_icon,
                                        _file_title,
                                        _file_subtitle,
                                        _file_url];
    case DEWelcomeWindowSidebarItemSubtypeTab:
      return
        [NSString stringWithFormat:@"%@ - tab \n\t icon: %@; \n\t title: %@; \n\t index: %ld; \n\t current: %@; \n",
                                   [super description],
                                   _tab_icon,
                                   _tab_title,
                                   static_cast<long>(_tab_index),
                                   _tab_current ? @"YES" : @"NO"];
    default:
      DEReportMustFix(@"Unknown DEWelcomeWindowSidebarItem subtype: %tu", static_cast<NSUInteger>(_subtype));
      return [super description];
  }
}

- (void)matchTemplate:(nullable NS_NOESCAPE DEWelcomeWindowSidebarItemTemplateMatchHandler)templateMatchHandler
                 file:(nullable NS_NOESCAPE DEWelcomeWindowSidebarItemFileMatchHandler)fileMatchHandler
                  tab:(nullable NS_NOESCAPE DEWelcomeWindowSidebarItemTabMatchHandler)tabMatchHandler
{
  switch (_subtype) {
    case DEWelcomeWindowSidebarItemSubtypeTemplate:
      if (templateMatchHandler) {
        templateMatchHandler(_template_icon, _template_title, _template_subtitle, _template_key);
      }
      return;
    case DEWelcomeWindowSidebarItemSubtypeFile:
      if (fileMatchHandler) {
        fileMatchHandler(_file_icon, _file_title, _file_subtitle, _file_url);
      }
      return;
    case DEWelcomeWindowSidebarItemSubtypeTab:
      if (tabMatchHandler) {
        tabMatchHandler(_tab_icon, _tab_title, _tab_index, _tab_current);
      }
      return;
    default:
      DEReportMustFix(@"Unknown DEWelcomeWindowSidebarItem subtype: %tu", static_cast<NSUInteger>(_subtype));
      return;
  }
}

@end

NS_ASSUME_NONNULL_END
